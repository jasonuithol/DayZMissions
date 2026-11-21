#!/usr/bin/env python3
"""Pack mods/<Name>/ into build/@<Name>/addons/<name>.pbo (uncompressed) and, if the
signing key ~/.dayz-keys/<SIGN_KEY>.biprivatekey exists (default key: tarbaby), sign it
with tools/sign_pbo.sh and put the public <key>.bikey into build/@<Name>/keys/. An extras/
folder (files for server admins, like types.xml entries) is copied to build/@<Name>/extras/
as is, not packed. A pbos/ folder holds more pbos of the mod's own, one per folder in it, each
packed whole into addons/<folder>.pbo under the path in its $PBOPREFIX$ file (game paths, say
DZ\\anims\\workspaces\\player\\player_main to replace the game's own files there)."""
import hashlib, os, shutil, struct, subprocess, sys

SIGN_KEY = os.environ.get('SIGN_KEY', 'tarbaby')

def pack(files, prefix, path):
    files.sort()
    entry = lambda fname, packing, size: fname.encode() + b'\0' + struct.pack('<IIIII', packing, size, 0, 0, size)
    out = entry('', 0x56657273, 0) + b'prefix\0' + prefix.encode() + b'\0\0'
    for fname, data in files:
        out += entry(fname, 0, len(data))
    out += entry('', 0, 0)
    out += b''.join(data for _, data in files)
    out += b'\0' + hashlib.sha1(out).digest()
    with open(path, 'wb') as f:
        f.write(out)

def folder_files(src):
    files = []
    for root, dirs, names in os.walk(src):
        for n in sorted(names):
            if root == src and n == '$PBOPREFIX$':
                continue
            full = os.path.join(root, n)
            files.append((os.path.relpath(full, src).replace('/', '\\'), open(full, 'rb').read()))
    return files

def build(src, dst_root):
    name = os.path.basename(os.path.normpath(src))
    files = []
    extras = os.path.join(src, 'extras')
    for root, dirs, names in os.walk(src):
        if root == src and 'extras' in dirs:
            dirs.remove('extras')  # shipped beside addons/, not packed
        if root == src and 'pbos' in dirs:
            dirs.remove('pbos')  # packed as pbos of their own, below
        if root == src and 'screenshots' in dirs:
            dirs.remove('screenshots')  # for the repo and the Workshop page, not the game
        for n in sorted(names):
            if root == src and (n.startswith('workshop.') or n in ('preview.png', 'CHANGELOG.md')):
                continue  # Workshop metadata, not mod content
            full = os.path.join(root, n)
            files.append((os.path.relpath(full, src).replace('/', '\\'), open(full, 'rb').read()))

    addons = os.path.join(dst_root, '@' + name, 'addons')
    os.makedirs(addons, exist_ok=True)
    for old in os.listdir(addons):
        os.remove(os.path.join(addons, old))  # a pbo dropped from pbos/ goes too
    pbos = [name.lower() + '.pbo']
    pack(files, name, os.path.join(addons, pbos[0]))
    more = os.path.join(src, 'pbos')
    if os.path.isdir(more):
        for sub in sorted(os.listdir(more)):
            folder = os.path.join(more, sub)
            prefix_file = os.path.join(folder, '$PBOPREFIX$')
            if not os.path.isfile(prefix_file):
                continue
            prefix = open(prefix_file).read().strip()
            pbos.append(sub.lower() + '.pbo')
            extra = folder_files(folder)
            pack(extra, prefix, os.path.join(addons, pbos[-1]))
            files += extra
    extras_dst = os.path.join(dst_root, '@' + name, 'extras')
    if os.path.isdir(extras_dst):
        shutil.rmtree(extras_dst)
    if os.path.isdir(extras):
        shutil.copytree(extras, extras_dst)
    # No mod.cpp: Workshop mods ship only meta.cpp (the launcher crashed on ours).
    # meta.cpp is what the DayZ launcher / DZSA read to tie the folder to its Workshop item
    id_file = os.path.join(src, 'workshop.id')
    if os.path.exists(id_file):
        with open(os.path.join(dst_root, '@' + name, 'meta.cpp'), 'w') as f:
            f.write('protocol = 1;\npublishedid = %s;\nname = "%s";\n' % (open(id_file).read().strip(), name))

    keys = os.path.expanduser('~/.dayz-keys')
    signed = ''
    if os.path.exists(os.path.join(keys, SIGN_KEY + '.biprivatekey')):
        tools = os.path.dirname(os.path.abspath(__file__))
        for pbo in pbos:
            subprocess.run([os.path.join(tools, 'sign_pbo.sh'), SIGN_KEY, os.path.join(addons, pbo)], check=True)
        keydir = os.path.join(dst_root, '@' + name, 'keys')
        os.makedirs(keydir, exist_ok=True)
        shutil.copy(os.path.join(keys, SIGN_KEY + '.bikey'), keydir)
        signed = ', signed with ' + SIGN_KEY
    print('built @%s (%d files%s)' % (name, len(files), signed))

if __name__ == '__main__':
    build(sys.argv[1], sys.argv[2])
