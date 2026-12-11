function [status, out] = runInTerminal(innerCmd, timeoutSec)
%RUNINTERMINAL Run a shell command in macOS Terminal (not as a child of MATLAB)
%and wait for it to finish.
%
%   [status, out] = runInTerminal(innerCmd)
%   [status, out] = runInTerminal(innerCmd, timeoutSec)
%
%   Why: processes started with system()/unix() inherit MATLAB's low
%   scheduling priority (nice 19 on matlab_helper). Asking Terminal to run
%   the command gives it Terminal's normal priority instead.
%
%   innerCmd    bash command line, e.g. the conda-activate + python command.
%               Do NOT add "2>&1" or output redirection; this function
%               captures stdout and stderr itself.
%   timeoutSec  give up waiting after this many seconds (default 3600)
%
%   status      exit code of innerCmd (0 = success)
%   out         everything innerCmd printed (stdout + stderr)
%
%   First use: macOS will ask whether MATLAB may control Terminal.
%   Click OK (System Settings > Privacy & Security > Automation).
%
%   Tip: to have the Terminal window close itself when done, set
%   Terminal > Settings > Profiles > Shell > "When the shell exits" to
%   "Close if the shell exited cleanly".

    if nargin < 2, timeoutSec = 3600; end

    base       = tempname;              % e.g. /var/folders/.../tp1234abcd
    scriptFile = [base '.sh'];
    logFile    = [base '.log'];
    doneFile   = [base '.done'];

    % ---- Write a small bash script (avoids nested-quoting problems) ----
    fid = fopen(scriptFile, 'w');
    if fid < 0
        error('runInTerminal:write', 'Could not create %s', scriptFile);
    end
    fprintf(fid, '#!/bin/bash\n');
    fprintf(fid, '{ %s ; } > "%s" 2>&1\n', innerCmd, logFile);
    fprintf(fid, 'echo $? > "%s.tmp" && mv "%s.tmp" "%s"\n', doneFile, doneFile, doneFile);
    fprintf(fid, 'exit\n');
    fclose(fid);
    system(sprintf('chmod +x "%s"', scriptFile));

    % ---- Ask Terminal to run it ----
    osa = sprintf(['osascript -e ''tell application "Terminal" to ' ...
                   'do script "/bin/bash \\"%s\\""'''], scriptFile);
    [st, msg] = system(osa);
    if st ~= 0
        error('runInTerminal:osascript', 'osascript failed:\n%s', msg);
    end

    % ---- Wait for the done file ----
    t0 = tic;
    while ~isfile(doneFile)
        if toc(t0) > timeoutSec
            error('runInTerminal:timeout', ...
                  'Timed out after %d s. Partial output is in %s', timeoutSec, logFile);
        end
        pause(0.25);
    end

    status = str2double(strtrim(fileread(doneFile)));
    if isfile(logFile)
        out = fileread(logFile);
    else
        out = '';
    end

    % ---- Clean up ----
    delete(scriptFile);
    delete(doneFile);
    if isfile(logFile), delete(logFile); end
end