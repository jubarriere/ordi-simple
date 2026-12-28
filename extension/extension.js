import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import Meta from 'gi://Meta';
import GLib from 'gi://GLib';
import Shell from 'gi://Shell';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Volume from 'resource:///org/gnome/shell/ui/status/volume.js';
import * as FondMenu from 'resource:///org/gnome/shell/ui/backgroundMenu.js';
import {MAIL} from './reglages.js';

const maison = GLib.get_home_dir();
const BOUTONS = [
  {nom: 'Internet', icone: 'internet', classes: ['org.mozilla.firefox', 'firefox'],
   cmd: ['firefox', '--profile', `${maison}/.internet-firefox`]},
  {nom: 'Courrier', icone: 'courrier', classes: ['courrier'],
   cmd: ['firefox', '--new-instance', '--profile', `${maison}/.courrier-firefox`, '--name', 'courrier', '--class', 'courrier', MAIL]},
  {nom: 'Écrire', icone: 'ecrire', classes: ['libreoffice-writer'], cmd: ['/usr/local/bin/ordi-simple-ecrire']},
  {nom: 'Mes fichiers', icone: 'fichiers', dossier: 'Mes fichiers', classes: ['org.gnome.nautilus'], cmd: ['nautilus', '--new-window', `${maison}/Mes fichiers`]},
  {nom: 'Capture', icone: 'capture', capture: true},
  {nom: 'Couper le son', icone: 'muet', muet: true, direct: true, cmd: ['wpctl', 'set-mute', '@DEFAULT_AUDIO_SINK@', 'toggle']},
  {nom: 'Moins fort', icone: 'moins', direct: true, cmd: ['wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', '10%-']},
  {nom: 'Plus fort', icone: 'plus', direct: true, cmd: ['wpctl', 'set-volume', '-l', '1.0', '@DEFAULT_AUDIO_SINK@', '10%+']},
  {nom: 'Éteindre', icone: 'eteindre', classes: [], cmd: ['gnome-session-quit', '--power-off']},
];

const JOURS = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const MOIS = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

export default class Barre extends Extension {
  enable() {
    this._liens = [];   // [objet, identifiant du signal]
    this._minuteurs = [];
    this._attente = new Map();
    // Pas de vue d'ensemble à l'ouverture : on dit à GNOME qu'il n'y en a pas, le temps du démarrage.
    // Ne jamais la fermer pendant le démarrage : un voile invisible resterait sur l'écran.
    if (Main.layoutManager._startingUp) {
      this._sansVueDebut = true;
      Main.sessionMode.hasOverview = false;
    }
    this._barre = new St.BoxLayout({style_class: 'os-barre', reactive: true});
    for (const b of BOUTONS) this._barre.add_child(this._bouton(b));
    Main.layoutManager.addChrome(this._barre, {affectsStruts: true, trackFullscreen: true});
    this._place = () => {
      const m = Main.layoutManager.primaryMonitor;
      if (!m || !this._barre) return;
      this._barre.set_width(m.width);
      const [, h] = this._barre.get_preferred_height(m.width);
      this._barre.set_position(m.x, m.y + m.height - Math.ceil(h));
    };
    this._ecran = Main.layoutManager.connect('monitors-changed', this._place);
    this._taille = this._barre.connect('notify::height', this._place);
    this._place();
    // Chaque ajout est indépendant : si l'un échoue, la barre reste utilisable
    for (const f of ['_verrouille', '_horloge', '_son', '_batterie', '_fenetres'])
      try { this[f](); } catch (e) { console.error(`barre: ${f}: ${e.message}`); }
  }

  _verrouille() {
    // Ni vue d'ensemble, ni recherche, ni liste d'applications
    const sansVue = () => {
      this._finDebut();
      if (Main.overview.visible) Main.overview.hide();   // sans danger une fois le démarrage fini
      for (const f of ['show', 'toggle', 'showApps']) Main.overview[f] = () => {};
      if (Main.overview._swipeTracker) Main.overview._swipeTracker.enabled = false;
    };
    if (Main.layoutManager._startingUp)
      this._liens.push([Main.layoutManager, Main.layoutManager.connect('startup-complete', sansVue)]);
    else sansVue();
    // Ni menu du bureau, ni menus en haut (l'heure, la batterie et le Wi-Fi restent affichés)
    FondMenu.BackgroundMenu.prototype.open = function () {};
    const haut = Main.panel.statusArea;
    this._caches = Object.entries(haut)
      .filter(([nom, b]) => !['dateMenu', 'quickSettings'].includes(nom) && b?.container)
      .map(([, b]) => b.container);
    for (const c of this._caches) c.hide();
    haut.dateMenu?.setSensitive?.(false);
    haut.quickSettings?.setSensitive?.(false);
  }

  _finDebut() {
    if (this._sansVueDebut) Main.sessionMode.hasOverview = true;
    this._sansVueDebut = false;
  }

  // Date en toutes lettres et météo de Paris, en haut de l'écran
  _horloge() {
    this._date = new St.Label({style_class: 'os-date', y_align: Clutter.ActorAlign.CENTER});
    Main.panel._centerBox.add_child(this._date);
    Main.panel.statusArea.dateMenu?.container.hide();
    const maj = () => {
      const d = GLib.DateTime.new_now_local(), h = d.get_hour();
      const j = JOURS[d.get_day_of_week() - 1], n = d.get_day_of_month();
      // La météo disparaît si elle date de plus de 2 heures (plus d'internet)
      const t = this._meteo && GLib.get_monotonic_time() - this._meteo.quand < 7.2e9 ? `   •   ${this._meteo.texte}` : '';
      this._date.text = `${j[0].toUpperCase()}${j.slice(1)} ${n === 1 ? '1er' : n} ${MOIS[d.get_month() - 1]} ${d.get_year()}   •   ${h} h ${String(d.get_minute()).padStart(2, '0')}${t}`;
      return GLib.SOURCE_CONTINUE;
    };
    maj();
    this._minuteurs.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 5, maj));
    // Météo : toutes les 20 minutes, ou chaque minute tant qu'elle n'est pas reçue
    let tour = 0;
    const demande = () => {
      if (tour++ % 20 === 0 || !this._meteo) this._chercheMeteo(maj);
      return GLib.SOURCE_CONTINUE;
    };
    demande();
    this._minuteurs.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 60, demande));
  }

  _chercheMeteo(fini) {
    const p = Gio.Subprocess.new(['curl', '-fsS', '-m', '15',
      'https://api.open-meteo.com/v1/forecast?latitude=48.8566&longitude=2.3522&current=temperature_2m,weather_code&timezone=Europe%2FParis'],
      Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
    p.communicate_utf8_async(null, null, (_p, res) => {
      try {
        const [, sortie] = p.communicate_utf8_finish(res);
        if (!this._date || !p.get_successful()) return;
        const c = JSON.parse(sortie).current, k = c.weather_code;
        const ciel = k <= 1 ? 'beau temps' : k === 2 ? 'éclaircies' : k === 3 ? 'nuageux' : k <= 48 ? 'brouillard'
          : k <= 57 ? 'bruine' : k <= 67 ? 'pluie' : k <= 77 ? 'neige' : k <= 82 ? 'averses' : k <= 86 ? 'averses de neige' : 'orage';
        this._meteo = {texte: `Paris : ${Math.round(c.temperature_2m) || 0}°, ${ciel}`, quand: GLib.get_monotonic_time()};
        fini();
      } catch (e) { console.error(`barre: météo: ${e.message}`); }
    });
  }

  // Le bouton « Couper le son » montre si le son est coupé
  _son() {
    const mix = Volume.getMixerControl();
    let sortie = null, id = 0;
    const maj = () => this._montreMuet(!!sortie?.is_muted);
    const change = () => {
      if (sortie && id) sortie.disconnect(id);
      sortie = mix.get_default_sink();
      id = sortie ? sortie.connect('notify::is-muted', maj) : 0;
      maj();
    };
    this._finSon = () => { if (sortie && id) sortie.disconnect(id); };
    this._liens.push([mix, mix.connect('default-sink-changed', change)], [mix, mix.connect('state-changed', change)]);
    change();
  }

  _montreMuet(muet) {
    const b = this._muet;
    if (!b) return;
    b.nom.text = muet ? 'Remettre le son' : 'Couper le son';
    b.bouton.accessible_name = b.nom.text;
    if (muet) b.bouton.add_style_class_name('os-coupe'); else b.bouton.remove_style_class_name('os-coupe');
  }

  // Grand message rouge quand il faut brancher le chargeur
  _batterie() {
    this._alerte = new St.BoxLayout({style_class: 'os-alerte', visible: false});
    this._alerte.add_child(new St.Label({text: 'La batterie est faible : branchez le chargeur', x_expand: true, x_align: Clutter.ActorAlign.CENTER}));
    Main.layoutManager.addChrome(this._alerte, {affectsStruts: false});
    this._up = Gio.DBusProxy.new_for_bus_sync(Gio.BusType.SYSTEM, Gio.DBusProxyFlags.NONE, null,
      'org.freedesktop.UPower', '/org/freedesktop/UPower/devices/DisplayDevice', 'org.freedesktop.UPower.Device', null);
    const lit = n => this._up.get_cached_property(n)?.deepUnpack();
    const maj = () => this._montreBatterie(lit('IsPresent'), lit('Percentage'), lit('State'));
    this._liens.push([this._up, this._up.connect('g-properties-changed', maj)]);
    maj();
  }

  _montreBatterie(presente, pourcent, etat) {
    const a = this._alerte, m = Main.layoutManager.primaryMonitor;
    a.visible = !!presente && etat === 2 && pourcent <= 20;   // 2 = sur batterie
    if (!a.visible || !m) return;
    a.set_width(m.width);
    a.set_position(m.x, m.y + Main.panel.height);
  }

  // Les fenêtres s'ouvrent toujours en grand
  _fenetres() {
    this._liens.push([global.display, global.display.connect_after('window-created', (_d, f) => {
      if (f.get_window_type() !== Meta.WindowType.NORMAL) return;
      this._minuteurs.push(GLib.timeout_add(GLib.PRIORITY_DEFAULT, 150, () => {
        try {
          if (f.get_compositor_private() && f.can_maximize())
            if (Meta.MaximizeFlags && f.get_maximized) f.maximize(Meta.MaximizeFlags.BOTH); else f.maximize();
        } catch (e) { console.error(`barre: fenêtre: ${e.message}`); }
        return GLib.SOURCE_REMOVE;
      }));
    })]);
  }

  _bouton(b) {
    const boite = new St.BoxLayout({x_align: Clutter.ActorAlign.CENTER});
    boite.layout_manager.orientation = Clutter.Orientation.VERTICAL;
    boite.add_child(new St.Icon({
      gicon: Gio.icon_new_for_string(`${this.path}/${b.icone}.svg`),
      icon_size: 68, x_align: Clutter.ActorAlign.CENTER}));
    const nom = new St.Label({text: b.nom, style_class: 'os-nom', x_align: Clutter.ActorAlign.CENTER});
    boite.add_child(nom);
    const bouton = new St.Button({style_class: 'os-bouton', child: boite, can_focus: true,
      accessible_name: b.nom, x_expand: true, x_align: Clutter.ActorAlign.CENTER});
    bouton.connect('clicked', () => this._ouvre(b));
    if (b.muet) this._muet = {bouton, nom};
    return bouton;
  }

  _ouvre(b) {
    if (b.capture) { this._capture(); return; }
    if (b.direct) { this._lance(b); return; }
    const f = global.get_window_actors().map(a => a.meta_window)
      .filter(w => b.classes.includes((w.get_wm_class() ?? '').toLowerCase()) && !w.skip_taskbar)
      .sort((x, y) => y.get_user_time() - x.get_user_time())[0];
    if (f && b.dossier && f.title !== b.dossier) {
      // Ailleurs que dans « Mes fichiers » : on y revient dans une fenêtre neuve
      const vieilles = global.get_window_actors().map(a => a.meta_window)
        .filter(w => b.classes.includes((w.get_wm_class() ?? '').toLowerCase()));
      this._lance(b);
      this._minuteurs.push(GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1500, () => {
        const reste = global.get_window_actors().map(a => a.meta_window);
        for (const w of vieilles) if (reste.includes(w)) w.delete(global.get_current_time());
        return GLib.SOURCE_REMOVE;
      }));
      return;
    }
    if (f) { Main.activateWindow(f); return; }
    // Évite d'ouvrir dix fenêtres si on clique plusieurs fois pendant le chargement
    const t = GLib.get_monotonic_time();
    if (t - (this._attente.get(b.nom) ?? -1e9) < 8e6) return;
    this._attente.set(b.nom, t);
    this._lance(b);
  }

  // Photographie l'écran et range l'image dans « Mes fichiers »
  _capture() {
    if (this._enCours) return;
    this._enCours = true;
    const fin = (texte, ok) => { this._enCours = false; this._message(texte, ok); };
    try {
      const d = GLib.DateTime.new_now_local();
      const jour = d.get_day_of_month() === 1 ? '1er' : d.get_day_of_month();
      const deux = n => String(n).padStart(2, '0');
      const dossier = `${maison}/Mes fichiers`;
      GLib.mkdir_with_parents(dossier, 0o755);
      const f = Gio.File.new_for_path(`${dossier}/Capture du ${jour} ${MOIS[d.get_month() - 1]} ${d.get_year()} à ${d.get_hour()}h${deux(d.get_minute())} et ${deux(d.get_second())}s.png`);
      const flux = f.replace(null, false, Gio.FileCreateFlags.NONE, null);
      new Shell.Screenshot().screenshot(false, flux, (o, res) => {
        try {
          o.screenshot_finish(res);
          flux.close(null);
          fin('Capture enregistrée dans « Mes fichiers »', true);
        } catch (e) {
          console.error(`barre: capture: ${e.message}`);
          try { flux.close(null); f.delete(null); } catch {}
          fin("La capture n'a pas marché", false);
        }
      });
    } catch (e) { console.error(`barre: capture: ${e.message}`); fin("La capture n'a pas marché", false); }
  }

  // Petit message affiché 4 secondes sous la barre du haut
  _message(texte, ok) {
    if (!this._barre) return;
    this._info?.destroy();
    const m = Main.layoutManager.primaryMonitor;
    const info = new St.BoxLayout({style_class: ok ? 'os-alerte os-ok' : 'os-alerte'});
    info.add_child(new St.Label({text: texte, x_expand: true, x_align: Clutter.ActorAlign.CENTER}));
    Main.layoutManager.addChrome(info, {affectsStruts: false});
    info.set_width(m.width);
    info.set_position(m.x, m.y + Main.panel.height);
    this._info = info;
    this._minuteurs.push(GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 4, () => {
      if (this._info === info) { info.destroy(); this._info = null; }
      return GLib.SOURCE_REMOVE;
    }));
  }

  _lance(b) {
    try { Gio.Subprocess.new(b.cmd, Gio.SubprocessFlags.NONE); }
    catch (e) { console.error(`barre: ${b.nom}: ${e.message}`); }
  }

  disable() {
    this._finDebut();
    this._finSon?.();
    for (const [o, id] of this._liens) o.disconnect(id);
    for (const id of this._minuteurs) if (GLib.MainContext.default().find_source_by_id(id)) GLib.source_remove(id);
    this._date?.destroy();
    this._alerte?.destroy();
    this._info?.destroy();
    this._info = null;
    this._meteo = this._date = this._alerte = this._up = this._muet = this._finSon = null;
    Main.panel.statusArea.dateMenu?.container.show();
    for (const f of ['show', 'toggle', 'showApps']) delete Main.overview[f];
    if (Main.overview._swipeTracker) Main.overview._swipeTracker.enabled = true;
    delete FondMenu.BackgroundMenu.prototype.open;
    Main.panel.statusArea.dateMenu?.setSensitive(true);
    Main.panel.statusArea.quickSettings?.setSensitive(true);
    Main.layoutManager.disconnect(this._ecran);
    for (const c of this._caches ?? []) c.show();
    this._caches = null;
    Main.layoutManager.removeChrome(this._barre);
    this._barre.disconnect(this._taille);
    this._barre.destroy();
    this._barre = null;
    this._attente = null;
  }
}
