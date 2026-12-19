#!/usr/bin/env python3
"""Conservative packaging check. Review the file list before sharing."""
import re
from pathlib import Path, PurePosixPath
import stat
import sys
import zipfile

patterns = [
    rb"/U[s]ers/[^/\x00]+/",
    rb"/private/var/folders/[\w-]+/",
    rb"gh[pousr]_[0-9A-Za-z]{30,}",
    rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----",
    rb"xox[baprs]-[0-9A-Za-z-]{16,}",
    rb"sk-[a-zA-Z0-9_-]{24,}",
    rb"[\w+.-]+@elicit\.[a-z]+",
]
for path in sys.argv[1:]:
    with zipfile.ZipFile(path) as archive:
        for info in archive.infolist():
            file = PurePosixPath(info.filename)
            assert not file.is_absolute() and not {".git", ".env", "..", ".DS_Store", "__MACOSX", "History", "Presets", "settings.json", "preferences.plist"}.intersection(file.parts), file
            data = archive.read(info)
            if stat.S_ISLNK(info.external_attr >> 16):
                assert file.name == "lights" and data == b"ChristmasLights", file
            for pattern in patterns:
                assert not re.search(pattern,data), "Review " + str(file)
        print("PASS archive scan of %d entries in %s" % (len(archive.infolist()), Path(path).name))
