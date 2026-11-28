import GLib from 'gi://GLib';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {ControlsState} from 'resource:///org/gnome/shell/ui/overviewControls.js';
import {WorkspaceBackground} from 'resource:///org/gnome/shell/ui/workspace.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

function interpolate(a, b, fraction) {
    return a + (b - a) * fraction;
}

function pixels(value) {
    return `${value.toFixed(2)}px`;
}

export default class WorkspacePreviewBorders extends Extension {
    enable() {
        // Both views reuse WorkspaceBackground. CSS has no mode-specific class.
        this._overviewState = Main.overview._overview?.controls?._stateAdjustment;
        this._prototype = WorkspaceBackground.prototype;
        this._originalRadius = this._prototype._updateBorderRadius;
        if (!this._overviewState || typeof this._originalRadius !== 'function')
            throw new Error('Workspace preview internals are unavailable on this GNOME Shell.');

        this._settings = this.getSettings();
        this._themeContext = St.ThemeContext.get_for_stage(global.stage);
        this._actors = new Map();
        this._idleId = 0;

        const extension = this;
        const applyNativeRadius = this._originalRadius;
        this._radiusHook = function (...args) {
            applyNativeRadius.apply(this, args);
            extension._track(this);
            extension._queueUpdate();
        };
        this._prototype._updateBorderRadius = this._radiusHook;

        this._settingsId = this._settings.connect('changed', () => this._queueUpdate());
        this._stateId = this._overviewState.connect('notify::value', () => this._queueUpdate());
        this._scaleId = this._themeContext.connect('notify::scale-factor', () => this._queueUpdate());
        this._monitorId = Main.layoutManager.connect('monitors-changed', () => {
            this._trackExisting(global.stage);
            this._queueUpdate();
        });
        this._trackExisting(Main.layoutManager.overviewGroup);
        this._queueUpdate();
    }

    _trackExisting(actor) {
        if (actor instanceof WorkspaceBackground)
            this._track(actor);
        for (const child of actor.get_children())
            this._trackExisting(child);
    }

    _track(actor) {
        if (!this._actors || this._actors.has(actor))
            return;
        const record = {
            originalStyle: actor.get_style(),
            appliedStyle: null,
            allocationId: actor.connect('notify::allocation', () => this._queueUpdate()),
            mappedId: actor.connect('notify::mapped', () => this._queueUpdate()),
            destroyId: actor.connect('destroy', () => this._actors?.delete(actor)),
        };
        this._actors.set(actor, record);
    }

    _queueUpdate() {
        if (!this._actors || this._idleId)
            return;
        this._idleId = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
            this._idleId = 0;
            this._updatePreviews();
            return GLib.SOURCE_REMOVE;
        });
    }

    _updatePreviews() {
        const state = this._overviewState.value;
        const overviewRadius = this._settings.get_int('overview-radius');
        const appRadius = this._settings.get_int('app-grid-radius');
        const width = this._settings.get_int('border-width');
        const chosenColor = this._settings.get_string('border-color');
        const useAccent = this._settings.get_boolean('use-system-color');
        const borderColor = useAccent || !/^#[0-9a-f]{6}$/i.test(chosenColor)
            ? '-st-accent-color' : chosenColor;
        const radius = state <= ControlsState.WINDOW_PICKER
            ? overviewRadius * Math.max(0, state)
            : interpolate(overviewRadius, appRadius,
                Math.min(1, state - ControlsState.WINDOW_PICKER));

        for (const [actor, record] of this._actors)
            this._updateActor(actor, record, radius, width, borderColor);
    }

    _updateActor(actor, record, radius, borderWidth, color) {
        const content = actor._bgManager?.backgroundActor?.content;
        const workarea = actor._workarea;
        if (!actor.mapped || !content || !workarea || actor.width <= 0)
            return;
        const [viewWidth, viewHeight] = actor.get_transformed_size();
        if (viewWidth < 2 || viewHeight < 2 || workarea.width <= 0 || workarea.height <= 0)
            return;

        const stageScale = this._themeContext.scale_factor;
        const layoutScale = viewWidth / actor.width;
        const backgroundScale = Math.min(viewWidth / workarea.width, viewHeight / workarea.height);
        if (layoutScale <= 0 || backgroundScale <= 0)
            return;

        // Express the user's radius on the screen, then convert it independently
        // to the widget's coordinates and the unscaled wallpaper texture.
        const diameterLimit = Math.min(viewWidth, viewHeight) / 2;
        const radiusOnScreen = Math.min(radius * stageScale, diameterLimit);
        const widthOnScreen = Math.min(borderWidth * stageScale, diameterLimit);
        const nodeScale = layoutScale * stageScale;
        const baseStyle = record.originalStyle?.trim() ?? '';
        const style = (baseStyle ? `${baseStyle.replace(/;$/, '')}; ` : '') +
            `border-radius: ${pixels(radiusOnScreen / nodeScale)}; ` +
            `border: ${pixels(widthOnScreen / nodeScale)} solid ${color}; ` +
            'padding: 0; box-shadow: none;';
        if (actor.get_style() !== style) {
            actor.set_style(style);
            record.appliedStyle = style;
        }

        const effectiveWidth = actor.get_theme_node().get_border_width(St.Side.TOP) * layoutScale;
        // Give the two antialiased curves clearance so the wallpaper does not
        // wash out the inner edge of a thin border at the corners.
        const cornerClearance = Math.min(effectiveWidth, stageScale * 0.75) *
            Math.min(1, radiusOnScreen / stageScale);
        const clipRadius = Math.max(0, radiusOnScreen - effectiveWidth + cornerClearance) /
            backgroundScale;
        if (Math.abs(content.rounded_clip_radius - clipRadius) > 0.01)
            content.rounded_clip_radius = clipRadius;
    }

    disable() {
        if (!this._actors)
            return;
        if (this._prototype._updateBorderRadius === this._radiusHook)
            this._prototype._updateBorderRadius = this._originalRadius;
        if (this._idleId)
            GLib.Source.remove(this._idleId);
        this._settings.disconnect(this._settingsId);
        this._overviewState.disconnect(this._stateId);
        this._themeContext.disconnect(this._scaleId);
        Main.layoutManager.disconnect(this._monitorId);
        for (const [actor, record] of this._actors) {
            actor.disconnect(record.allocationId);
            actor.disconnect(record.mappedId);
            actor.disconnect(record.destroyId);
            if (record.appliedStyle !== null && actor.get_style() === record.appliedStyle)
                actor.set_style(record.originalStyle);
            if (actor._bgManager?.backgroundActor?.content)
                this._originalRadius.call(actor);
        }
        this._actors = null;
        this._settings = null;
        this._overviewState = null;
        this._themeContext = null;
        this._prototype = null;
        this._originalRadius = null;
        this._radiusHook = null;
        this._idleId = 0;
    }
}
