function h = scatterISO(x, y, ISO, varargin)
%SCATTERISO Scatter plot of x vs y with ISO labels shown in hover data tips.
%
%   h = scatterISO(x, y, ISO)
%   h = scatterISO(x, y, ISO, Name, Value, ...)
%
%   x, y  : numeric vectors of length N
%   ISO   : cell array (or string array) of length N, e.g. {'CHN','USA','FRA'}
%   Name/Value pairs are passed straight to SCATTER (e.g. 'MarkerFaceColor','r').
%
%   Hovering over a point shows its ISO code plus its x and y values.
%   Requires R2019a or later for hover data tips; older releases fall back
%   to click-to-show data tips (Data Cursor mode).
%
%   Example:
%       x = [10 20 30]; y = [1 4 9]; ISO = {'CHN','USA','FRA'};
%       scatterISO(x, y, ISO);
%
% written by Claude
% Prompt by James Gerber Dec 7, 2026
% please write me a matlab function that takes three arguments: x (vector)
% y (vector) ISO (cell array) all of length N.   The output will be a
% scatter plot of x and y and if I hover over a point I see the value of ISO.  
    % --- Validate inputs -------------------------------------------------
    x = x(:);
    y = y(:);
    N = numel(x);

    if numel(y) ~= N || numel(ISO) ~= N
        error('scatterISO:sizeMismatch', ...
              'x, y and ISO must all have the same length (got %d, %d, %d).', ...
              N, numel(y), numel(ISO));
    end

    % Convert ISO to a column cell array of char vectors
    if isstring(ISO)
        ISO = cellstr(ISO(:));
    elseif iscell(ISO)
        ISO = ISO(:);
        for k = 1:N
            if isstring(ISO{k})
                ISO{k} = char(ISO{k});
            elseif ~ischar(ISO{k})
                ISO{k} = num2str(ISO{k});   % numbers or empties become text
            end
        end
    else
        error('scatterISO:badISO', 'ISO must be a cell array or string array.');
    end

    % --- Plot ------------------------------------------------------------
    h = scatter(x, y, 36, 'filled', varargin{:});

    if ~verLessThan('matlab', '9.6')   % R2019a+
        % Put ISO at the top of the data tip, then x and y
        rows = h.DataTipTemplate.DataTipRows;
        rows(1).Label = 'x';
        rows(2).Label = 'y';
        h.DataTipTemplate.DataTipRows = [dataTipTextRow('ISO', ISO); rows(:)];
    else
        % Fallback for older releases: click a point to see its label
        dcm = datacursormode(ancestor(h, 'figure'));
        dcm.Enable = 'on';
        dcm.UpdateFcn = @(~, evt) localTip(evt, h, ISO);
    end
end

function txt = localTip(evt, h, ISO)
    if evt.Target ~= h
        txt = '';
        return
    end
    idx = evt.DataIndex;
    pos = evt.Position;
    txt = {sprintf('ISO: %s', ISO{idx}), ...
           sprintf('x: %g', pos(1)), ...
           sprintf('y: %g', pos(2))};
end
