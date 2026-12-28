import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import Meta from 'gi://Meta';
import GLib from 'gi://GLib';
import Shell from 'gi://Shell';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Volume from 'resource:///org/gnome/shell/ui/status/volume.js';
import * as DesktopMenu from 'resource:///org/gnome/shell/ui/backgroundMenu.js';
import {MAIL} from './settings.js';

const home = GLib.get_home_dir();
// Button labels and on-screen messages are in French on purpose
const BUTTONS = [
  {label: 'Internet', icon: 'internet', classes: ['org.mozilla.firefox', 'firefox'],
   cmd: ['firefox', '--profile', `${home}/.internet-firefox`]},
  {label: 'Courrier', icon: 'mail', classes: ['mail'],
   cmd: ['firefox', '--new-instance', '--profile', `${home}/.mail-firefox`, '--name', 'mail', '--class', 'mail', MAIL]},
  {label: 'Écrire', icon: 'write', classes: ['libreoffice-writer'], cmd: ['/usr/local/bin/ordi-simple-write']},
  {label: 'Mes fichiers', icon: 'files', folder: 'Mes fichiers', classes: ['org.gnome.nautilus'], cmd: ['nautilus', '--new-window', `${home}/Mes fichiers`]},
  {label: 'Capture', icon: 'screenshot', screenshot: true},
  {label: 'Couper le son', icon: 'mute', muted: true, direct: true, cmd: ['wpctl', 'set-mute', '@DEFAULT_AUDIO_SINK@', 'toggle']},
  {label: 'Moins fort', icon: 'volume-down', direct: true, cmd: ['wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '10%-']},
  {label: 'Plus fort', icon: 'volume-up', direct: true, cmd: ['wpctl', 'set-volume', '-l', '1.0', '@DEFAULT_AUDIO_SINK@', '10%+']},
  {label: 'Éteindre', icon: 'power', classes: [], cmd: ['gnome-session-quit', '--power-off']},
];

const DAYS = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const MONTHS = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

export default class Bar extends Extension {
  enable() {
    this._signals = [];   // [object, signal id]
    this._timers = [];
    this._pending = new Map();
    // No overview at login: tell GNOME there is none while the session starts.
    // Never close it during startup: an invisible layer would stay on screen and swallow clicks.
    if (Main.layoutManager._startingUp) {
      this._noOverviewAtStart = true;
      Main.sessionMode.hasOverview = false;
    }
    this._bar = new St.BoxLayout({style_class: 'os-bar', reactive: true});
    for (const b of BUTTONS) this._bar.add_child(this._button(b));
    Main.layoutManager.addChrome(this._bar, {affectsStruts: true, trackFullscreen: true});
    this._reposition = () => {
      const m = Main.layoutManager.primaryMonitor;
      if (!m || !this._bar) return;
      this._bar.set_width(m.width);
      const [, h] = this._bar.get_preferred_height(m.width);
      this._bar.set_position(m.x, m.y + m.height - Math.ceil(h));
    };
    this._monitorSignal = Main.layoutManager.connect('monitors-changed', this._reposition);
    this._heightSignal = this._bar.connect('notify::height', this._reposition);
    this._reposition();
    // Each feature is independent: if one fails, the bar still works
    for (const f of ['_lockDown', '_clock', '_sound', '_battery', '_windows'])
      try { this[f](); } catch (e) { console.error(`bar: ${f}: ${e.message}`); }
  }

  _lockDown() {
    // No overview, no search, no application list
    const noOverview = () => {
      this._endStartup();
      if (Main.overview.visible) Main.overview.hide();   // safe once startup is complete
      for (const f of ['show', 'toggle', 'showApps']) Main.overview[f] = () => {};
      if (Main.overview._swipeTracker) Main.overview._swipeTracker.enabled = false;
    };
    if (Main.layoutManager._startingUp)
      this._signals.push([Main.layoutManager, Main.layoutManager.connect('startup-complete', noOverview)]);
    else noOverview();
    // No desktop menu and no top bar menus (time, battery and Wi-Fi stay visible)
    DesktopMenu.BackgroundMenu.prototype.open = function () {};
    const top = Main.panel.statusArea;
    this._hidden = Object.entries(top)
      .filter(([label, b]) => !['dateMenu', 'quickSettings'].includes(label) && b?.container)
      .map(([, b]) => b.container);
    for (const c of this._hidden) c.hide();
    top.dateMenu?.setSensitive?.(false);
    top.quickSettings?.setSensitive?.(false);
  }

  _endStartup() {
    if (this._noOverviewAtStart) Main.sessionMode.hasOverview = true;
    this._noOverviewAtStart = false;
  }

  // Full date and Paris weather at the top of the screen
  _clock() {
    this._date = new St.Label({style_class: 'os-date', y_align: Clutter.ActorAlign.CENTER});
    Main.panel._centerBox.add_child(this._date);
    Main.panel.statusArea.dateMenu?.container.hide();
    const update = () => {
      const d = GLib.DateTime.new_now_local(), h = d.get_hour();
      const j = DAYS[d.get_day_of_week() - 1], n = d.get_day_of_month();
      // Hide the weather when it is more than 2 hours old (no internet)
      const t = this._weather && GLib.get_monotonic_time() - this._weather.time < 7.2e9 ? `   •   ${this._weather.text}` : '';
      this._date.text = `${j[0].toUpperCase()}${j.slice(1)} ${n === 1 ? '1er' : n} ${MONTHS[d.get_month() - 1]} ${d.get_year()}   •   ${h} h ${String(d.get_minute()).padStart(2, '0')}${t}`;
      return GLib.SOURCE_CONTINUE;
    };
    update();
    this._timers.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 5, update));
    // Weather: every 20 minutes, or every minute until it is received
    let count = 0;
    const request = () => {
      if (count++ % 20 === 0 || !this._weather) this._fetchWeather(update);
      return GLib.SOURCE_CONTINUE;
    };
    request();
    this._timers.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 60, request));
  }

  _fetchWeather(done) {
    const p = Gio.Subprocess.new(['curl', '-fsS', '-m', '15',
      'https://api.open-meteo.com/v1/forecast?latitude=48.8566&longitude=2.3522&current=temperature_2m,weather_code&timezone=Europe%2FParis'],
      Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
    p.communicate_utf8_async(null, null, (_p, res) => {
      try {
        const [, output] = p.communicate_utf8_finish(res);
        if (!this._date || !p.get_successful()) return;
        const c = JSON.parse(output).current, k = c.weather_code;
        const sky = k <= 1 ? 'beau temps' : k === 2 ? 'éclaircies' : k === 3 ? 'nuageux' : k <= 48 ? 'brouillard'
          : k <= 57 ? 'bruine' : k <= 67 ? 'pluie' : k <= 77 ? 'neige' : k <= 82 ? 'averses' : k <= 86 ? 'averses de neige' : 'orage';
        this._weather = {text: `Paris : ${Math.round(c.temperature_2m) || 0}°, ${sky}`, time: GLib.get_monotonic_time()};
        done();
      } catch (e) { console.error(`bar: weather: ${e.message}`); }
    });
  }

  // The mute button shows whether the sound is off
  _sound() {
    const mixer = Volume.getMixerControl();
    let output = null, id = 0;
    const update = () => this._showMuted(!!output?.is_muted);
    const onChange = () => {
      if (output && id) output.disconnect(id);
      output = mixer.get_default_sink();
      id = output ? output.connect('notify::is-muted', update) : 0;
      update();
    };
    this._stopSound = () => { if (output && id) output.disconnect(id); };
    this._signals.push([mixer, mixer.connect('default-sink-changed', onChange)], [mixer, mixer.connect('state-changed', onChange)]);
    onChange();
  }

  _showMuted(muted) {
    const b = this._muteButton;
    if (!b) return;
    b.label.text = muted ? 'Remettre le son' : 'Couper le son';
    b.button.accessible_name = b.label.text;
    if (muted) b.button.add_style_class_name('os-bar__button--muted'); else b.button.remove_style_class_name('os-bar__button--muted');
  }

  // Large red message when the charger must be plugged in
  _battery() {
    this._alert = new St.BoxLayout({style_class: 'os-alert', visible: false});
    this._alert.add_child(new St.Label({text: 'La batterie est faible : branchez le chargeur', x_expand: true, x_align: Clutter.ActorAlign.CENTER}));
    Main.layoutManager.addChrome(this._alert, {affectsStruts: false});
    this._up = Gio.DBusProxy.new_for_bus_sync(Gio.BusType.SYSTEM, Gio.DBusProxyFlags.NONE, null,
      'org.freedesktop.UPower', '/org/freedesktop/UPower/devices/DisplayDevice', 'org.freedesktop.UPower.Device', null);
    const read = n => this._up.get_cached_property(n)?.deepUnpack();
    const update = () => this._showBattery(read('IsPresent'), read('Percentage'), read('State'));
    this._signals.push([this._up, this._up.connect('g-properties-changed', update)]);
    update();
  }

  _showBattery(present, percent, state) {
    const a = this._alert, m = Main.layoutManager.primaryMonitor;
    a.visible = !!present && state === 2 && percent <= 20;   // 2 = running on battery
    if (!a.visible || !m) return;
    a.set_width(m.width);
    a.set_position(m.x, m.y + Main.panel.height);
  }

  // Windows always open maximized
  _windows() {
    this._signals.push([global.display, global.display.connect_after('window-created', (_d, f) => {
      if (f.get_window_type() !== Meta.WindowType.NORMAL) return;
      this._timers.push(GLib.timeout_add(GLib.PRIORITY_DEFAULT, 150, () => {
        try {
          if (f.get_compositor_private() && f.can_maximize())
            if (Meta.MaximizeFlags && f.get_maximized) f.maximize(Meta.MaximizeFlags.BOTH); else f.maximize();
        } catch (e) { console.error(`bar: window: ${e.message}`); }
        return GLib.SOURCE_REMOVE;
      }));
    })]);
  }

  _button(b) {
    const box = new St.BoxLayout({x_align: Clutter.ActorAlign.CENTER});
    box.layout_manager.orientation = Clutter.Orientation.VERTICAL;
    box.add_child(new St.Icon({
      gicon: Gio.icon_new_for_string(`${this.path}/${b.icon}.svg`),
      icon_size: 68, x_align: Clutter.ActorAlign.CENTER}));
    const label = new St.Label({text: b.label, style_class: 'os-bar__label', x_align: Clutter.ActorAlign.CENTER});
    box.add_child(label);
    const button = new St.Button({style_class: 'os-bar__button', child: box, can_focus: true,
      accessible_name: b.label, x_expand: true, x_align: Clutter.ActorAlign.CENTER});
    button.connect('clicked', () => this._open(b));
    if (b.muted) this._muteButton = {button, label};
    return button;
  }

  _open(b) {
    if (b.screenshot) { this._screenshot(); return; }
    if (b.direct) { this._launch(b); return; }
    const f = global.get_window_actors().map(a => a.meta_window)
      .filter(w => b.classes.includes((w.get_wm_class() ?? '').toLowerCase()) && !w.skip_taskbar)
      .sort((x, y) => y.get_user_time() - x.get_user_time())[0];
    if (f && b.folder && f.title !== b.folder) {
      // Browsing another folder: go back to "Mes fichiers" in a new window
      const oldWindows = global.get_window_actors().map(a => a.meta_window)
        .filter(w => b.classes.includes((w.get_wm_class() ?? '').toLowerCase()));
      this._launch(b);
      this._timers.push(GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1500, () => {
        const remaining = global.get_window_actors().map(a => a.meta_window);
        for (const w of oldWindows) if (remaining.includes(w)) w.delete(global.get_current_time());
        return GLib.SOURCE_REMOVE;
      }));
      return;
    }
    if (f) { Main.activateWindow(f); return; }
    // Avoid opening ten windows when the button is clicked repeatedly while loading
    const t = GLib.get_monotonic_time();
    if (t - (this._pending.get(b.label) ?? -1e9) < 8e6) return;
    this._pending.set(b.label, t);
    this._launch(b);
  }

  // Take a screenshot and save it in "Mes fichiers"
  _screenshot() {
    if (this._busy) return;
    this._busy = true;
    const finish = (text, ok) => { this._busy = false; this._message(text, ok); };
    try {
      const d = GLib.DateTime.new_now_local();
      const day = d.get_day_of_month() === 1 ? '1er' : d.get_day_of_month();
      const pad = n => String(n).padStart(2, '0');
      const folder = `${home}/Mes fichiers`;
      GLib.mkdir_with_parents(folder, 0o755);
      const f = Gio.File.new_for_path(`${folder}/Capture du ${day} ${MONTHS[d.get_month() - 1]} ${d.get_year()} à ${d.get_hour()}h${pad(d.get_minute())} et ${pad(d.get_second())}s.png`);
      const stream = f.replace(null, false, Gio.FileCreateFlags.NONE, null);
      new Shell.Screenshot().screenshot(false, stream, (o, res) => {
        try {
          o.screenshot_finish(res);
          stream.close(null);
          finish('Capture enregistrée dans « Mes fichiers »', true);
        } catch (e) {
          console.error(`bar: screenshot: ${e.message}`);
          try { stream.close(null); f.delete(null); } catch {}
          finish("La capture n'a pas marché", false);
        }
      });
    } catch (e) { console.error(`bar: screenshot: ${e.message}`); finish("La capture n'a pas marché", false); }
  }

  // Short message shown for 4 seconds below the top bar
  _message(text, ok) {
    if (!this._bar) return;
    this._info?.destroy();
    const m = Main.layoutManager.primaryMonitor;
    const info = new St.BoxLayout({style_class: ok ? 'os-alert os-alert--success' : 'os-alert'});
    info.add_child(new St.Label({text: text, x_expand: true, x_align: Clutter.ActorAlign.CENTER}));
    Main.layoutManager.addChrome(info, {affectsStruts: false});
    info.set_width(m.width);
    info.set_position(m.x, m.y + Main.panel.height);
    this._info = info;
    this._timers.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 4, () => {
      if (this._info === info) { info.destroy(); this._info = null; }
      return GLib.SOURCE_REMOVE;
    }));
  }

  _launch(b) {
    try { Gio.Subprocess.new(b.cmd, Gio.SubprocessFlags.NONE); }
    catch (e) { console.error(`bar: ${b.label}: ${e.message}`); }
  }

  disable() {
    this._endStartup();
    this._stopSound?.();
    for (const [o, id] of this._signals) o.disconnect(id);
    for (const id of this._timers) if (GLib.MainContext.default().find_source_by_id(id)) GLib.source_remove(id);
    this._date?.destroy();
    this._alert?.destroy();
    this._info?.destroy();
    this._info = null;
    this._weather = this._date = this._alert = this._up = this._muteButton = this._stopSound = null;
    Main.panel.statusArea.dateMenu?.container.show();
    for (const f of ['show', 'toggle', 'showApps']) delete Main.overview[f];
    if (Main.overview._swipeTracker) Main.overview._swipeTracker.enabled = true;
    delete DesktopMenu.BackgroundMenu.prototype.open;
    Main.panel.statusArea.dateMenu?.setSensitive(true);
    Main.panel.statusArea.quickSettings?.setSensitive(true);
    Main.layoutManager.disconnect(this._monitorSignal);
    for (const c of this._hidden ?? []) c.show();
    this._hidden = null;
    Main.layoutManager.removeChrome(this._bar);
    this._bar.disconnect(this._heightSignal);
    this._bar.destroy();
    this._bar = null;
    this._pending = null;
  }
}
