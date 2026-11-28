import Adw from 'gi://Adw';
import Gdk from 'gi://Gdk';
import Gio from 'gi://Gio';
import Gtk from 'gi://Gtk';

import {ExtensionPreferences, gettext as _} from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';

function addNumber(group, settings, key, title, subtitle, max) {
    const row = new Adw.SpinRow({
        title,
        subtitle,
        adjustment: new Gtk.Adjustment({lower: 0, upper: max, step_increment: 1, page_increment: 4}),
    });
    settings.bind(key, row, 'value', Gio.SettingsBindFlags.DEFAULT);
    group.add(row);
}

function toHex(color) {
    return '#' + [color.red, color.green, color.blue]
        .map(channel => Math.round(channel * 255).toString(16).padStart(2, '0'))
        .join('');
}

export default class Preferences extends ExtensionPreferences {
    fillPreferencesWindow(window) {
        const settings = this.getSettings();
        const page = new Adw.PreferencesPage({
            title: _('Prévias'),
            icon_name: 'view-grid-symbolic',
        });

        const corners = new Adw.PreferencesGroup({title: _('Cantos')});
        addNumber(corners, settings, 'overview-radius', _('Visão de Atividades'),
            _('Raio em pixels, de 0 a 48.'), 48);
        addNumber(corners, settings, 'app-grid-radius', _('Lançador de aplicativos'),
            _('Use o mesmo valor para igualar os cantos. Zero deixa os cantos retos.'), 48);
        page.add(corners);

        const border = new Adw.PreferencesGroup({title: _('Borda')});
        addNumber(border, settings, 'border-width', _('Espessura'),
            _('Espessura em pixels inteiros. Zero oculta a borda.'), 6);

        const system = new Adw.SwitchRow({
            title: _('Usar a cor de destaque do GNOME'),
            subtitle: _('A borda acompanha a cor escolhida nas configurações do sistema.'),
        });
        settings.bind('use-system-color', system, 'active', Gio.SettingsBindFlags.DEFAULT);
        border.add(system);

        const row = new Adw.ActionRow({title: _('Cor personalizada')});
        const color = new Gdk.RGBA();
        if (!color.parse(settings.get_string('border-color')))
            color.parse('#454a53');
        const picker = new Gtk.ColorDialogButton({
            dialog: new Gtk.ColorDialog({with_alpha: false}),
            rgba: color,
            valign: Gtk.Align.CENTER,
        });
        picker.connect('notify::rgba', () =>
            settings.set_string('border-color', toHex(picker.rgba)));
        row.add_suffix(picker);
        row.activatable_widget = picker;
        settings.bind('use-system-color', row, 'sensitive',
            Gio.SettingsBindFlags.GET | Gio.SettingsBindFlags.INVERT_BOOLEAN);
        border.add(row);
        page.add(border);
        window.add(page);
    }
}
