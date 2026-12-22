// Finder sidebar and view details. Maintained by Claude; macos.sh runs it.
//
//   osascript -l JavaScript finder.js check   report, change nothing
//   osascript -l JavaScript finder.js apply   fix whatever has drifted
//
// Prints one line per setting: ok, DRIFT or set. macOS blocks direct access to
// the sidebar's own files, so this uses the LSSharedFileList API instead.
ObjC.import('Foundation');
ObjC.import('CoreServices');
// These return untyped references, which JavaScript cannot read; retype them.
ObjC.bindFunction('LSSharedFileListCopyProperty', ['id', ['void *', 'id']]);
ObjC.bindFunction('LSSharedFileListItemCopyProperty', ['id', ['id', 'id']]);

const HOME = ObjC.unwrap($.NSHomeDirectory());

// Top to bottom. Everything else is removed from the sidebar.
const SIDEBAR = [
  `${HOME}/Developer`,
  HOME,
  `${HOME}/Documents`,
  `${HOME}/Downloads`,
  `${HOME}/Desktop`,
  '/Applications',
];

// Extra columns for list view, on top of Name.
const LIST_COLUMNS = ['dateModified', 'dateCreated', 'dateAdded', 'dateLastOpened', 'size', 'kind'];

const SFL = 'com.apple.LSSharedFileList';

const lines = [];
let applying = false;

// Compare, fix if applying, and report. `want` and `have()` are strings.
function settle(name, want, have, fix) {
  if (have() === want) { lines.push(`ok     ${name}`); return; }
  if (!applying) { lines.push(`DRIFT  ${name}`); return; }
  fix();
  lines.push(have() === want ? `set    ${name}` : `DRIFT  ${name} did not take`);
}

// --- Sidebar -----------------------------------------------------------------

const open = kind => $.LSSharedFileListCreate(null, kind, null);

function entries(list) {
  const snap = ObjC.castRefToObject($.LSSharedFileListCopySnapshot(list, null));
  return Array.from({ length: Number(snap.count) }, (_, i) => snap.objectAtIndex(i));
}

const text = value => value.isNil() ? 'unset' : ObjC.unwrap(value.description);

function flagOff(list, name) {
  settle(`sidebar ${name.split('.').pop()} off`, '0', () => text($.LSSharedFileListCopyProperty(list, $(name))),
    () => $.LSSharedFileListSetProperty(list, $(name), $.NSNumber.numberWithBool(false)));
}

function location(item) {  // a path, or the URL of a special item such as Trash
  const ref = $.LSSharedFileListItemCopyResolvedURL(item, 3, null);  // 3: no prompts, no mounting
  if (!ref) return '?';
  const url = ObjC.castRefToObject(ref);
  return ObjC.unwrap(url.isFileURL ? url.path : url.absoluteString);
}

const removeAll = list => entries(list).forEach(item => $.LSSharedFileListItemRemove(list, item));

function sidebar() {
  const favorites = open($.kLSSharedFileListFavoriteItems);
  settle('sidebar favorites', SIDEBAR.join(', '), () => entries(favorites).map(location).join(', '), () => {
    removeAll(favorites);
    SIDEBAR.slice().reverse().forEach(path => $.LSSharedFileListInsertItemURL(
      favorites, $.kLSSharedFileListItemBeforeFirst, null, null, $.NSURL.fileURLWithPathIsDirectory(path, true), null, null));
  });

  // Recents and Shared cannot be removed, only hidden.
  const top = open($(`${SFL}.TopSidebarSection`));
  const visible = () => entries(top).filter(item => text($.LSSharedFileListItemCopyProperty(item, $(`${SFL}.ItemIsHidden`))) !== '1');
  settle('sidebar Recents and Shared hidden', '0', () => String(visible().length), () => visible().forEach(
    item => $.LSSharedFileListItemSetProperty(item, $(`${SFL}.ItemIsHidden`), $.NSNumber.numberWithBool(true))));

  // iCloud Drive, AirDrop, Trash and so on are entries; drives and servers are flags,
  // which keep them hidden even when connected.
  const volumes = open($.kLSSharedFileListFavoriteVolumes);
  ['ShowHardDrives', 'ShowEjectableVolumes', 'ShowNetworkVolumes'].forEach(flag => flagOff(volumes, `${SFL}.FavoriteVolumes.${flag}`));
  const network = open($(`${SFL}.NetworkBrowser`));
  ['bonjourEnabled', 'connectedEnabled'].forEach(flag => flagOff(network, `com.apple.NetworkBrowser.${flag}`));
  settle('sidebar locations empty', '', () => entries(volumes).map(location).join(', '), () => removeAll(volumes));
}

// --- View details ------------------------------------------------------------

// Comparable text: macOS does not keep key order, and may return true as 1.
const stable = value => JSON.stringify(value, (_, v) => {
  if (typeof v === 'boolean') return Number(v);
  if (v === null || typeof v !== 'object' || Array.isArray(v)) return v;
  return Object.fromEntries(Object.keys(v).sort().map(k => [k, v[k]]));
});

function views() {
  const prefs = $.NSUserDefaults.alloc.initWithSuiteName('com.apple.finder');
  const edit = (key, change) => {
    const read = () => ObjC.deepUnwrap(prefs.objectForKey(key)) || {};
    const want = change(read());
    settle(`view details in ${key}`, stable(want), () => stable(read()), () => prefs.setObjectForKey($(want), key));
  };
  const listView = view => {
    if (!view) return;
    view.calculateAllSizes = true;  // folder sizes too
    if (Array.isArray(view.columns)) view.columns.forEach(c => { if (LIST_COLUMNS.includes(c.identifier)) c.visible = true; });
    else Object.keys(view.columns || {}).forEach(id => { if (LIST_COLUMNS.includes(id)) view.columns[id].visible = true; });
  };
  const all = settings => {
    listView(settings.ExtendedListViewSettingsV2);
    listView(settings.ListViewSettings);
    if (settings.IconViewSettings) settings.IconViewSettings.showItemInfo = true;
    return settings;
  };
  ['StandardViewSettings', 'FK_StandardViewSettings', 'DesktopViewSettings'].forEach(key => edit(key, all));
  edit('FK_DefaultListViewSettings', view => { listView(view); return view; });
}

function run(argv) {
  applying = argv[0] === 'apply';
  sidebar();
  views();
  return lines.join('\n');
}
