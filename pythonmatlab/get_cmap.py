import sys, json
from colormap_utils import fetch_cmap


cmap_hex, cmap_rgb = fetch_cmap(sys.argv[1])
print(json.dumps({
    "hex": [str(h) for h in cmap_hex],
    "rgb": [[float(v) for v in c] for c in cmap_rgb],
}))


# Claude wrote this:
# What I'd do instead: have MATLAB call your conda Python as an ordinary command. Python then runs completely outside MATLAB, with its own libraries, and sends the result back as JSON. For fetching a colormap, the extra overhead doesn't matter.

# Save this next to colormap_utils.py as get_cmap.py:

# python
# import sys, json
# from colormap_utils import fetch_cmap

# cmap_hex, cmap_rgb = fetch_cmap(sys.argv[1])
# print(json.dumps({
#     "hex": [str(h) for h in cmap_hex],
#     "rgb": [[float(v) for v in c] for c in cmap_rgb],
# }))

# Then in MATLAB:

# matlab
# pyexe    = "/Users/jsgerber/.conda/envs/staticmaps_env/bin/python";
# utilsDir = "/Users/jsgerber/source/jamesutils/pythonmatlab";

# cmd = sprintf('unset DYLD_LIBRARY_PATH DYLD_FALLBACK_LIBRARY_PATH; "%s" "%s" %s', ...
#               pyexe, fullfile(utilsDir, "get_cmap.py"), "neoncolorbar");
# [status, out] = system(cmd);
# if status ~= 0
#     error("get_cmap.py failed:\n%s", out);
# end

# lines    = splitlines(strtrim(out));
# s        = jsondecode(lines{end});   % last line = the JSON
# cmap_hex = s.hex;                    % cell array of char
# cmap_rgb = s.rgb;                    % N×3 double, ready for colormap()