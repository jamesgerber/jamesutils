function test_sov2csv
%TEST_SOV2CSV  Tests for sov2csv CSV quoting and layout.
%
%   test_sov2csv   % runs everything, errors on the first failure
%
%   Covered:
%     - plain text left unquoted; numeric fields still %f (6 decimals)
%     - comma, double quote, LF and CR fields quoted per RFC 4180
%     - embedded quotes doubled
%     - empty cell written as an empty field
%     - alternate delimiters (semicolon, tab)
%     - percent signs in data (fprintf format safety)
%     - char-matrix text fields (row access + deblank)
%     - numeric row-vector record count
%     - startfields reordering and appending of missing fields
%     - extralines and timestampflag preamble
%     - string-array text fields
%
%   Not covered: header quoting (MATLAB field names cannot contain
%   commas/quotes), empty 0-record structs, vos2sov input.
% Written with Deepseek

tmp = [tempname '.csv'];
cleanupObj = onCleanup(@() delete_if_exists_(tmp)); %#ok<NASGU>

% ---------- 1. plain text + numeric formatting ----------
s = struct();
s.name  = {'alpha'; 'beta'};
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    'alpha,1.000000'
    'beta,2.000000'});
pass_('plain text and %f numeric formatting');

% ---------- 2. comma in text ----------
s = struct();
s.name  = {'Smith, John'; 'plain'};
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    '"Smith, John",1.000000'
    'plain,2.000000'});
pass_('comma is quoted');

% ---------- 3. double quote in text ----------
s = struct();
s.name  = {'O"Brien'};
s.value = 1;
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    '"O""Brien",1.000000'});
pass_('embedded quote is doubled');

% ---------- 4. comma + quotes together ----------
s = struct();
s.name  = {'He said "hi", loudly'};
s.value = 1;
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    '"He said ""hi"", loudly",1.000000'});
pass_('comma and quote together');

% ---------- 5. LF inside a field ----------
s = struct();
s.name  = {sprintf('line1\nline2')};
s.value = 1;
sov2csv(s, tmp);
raw = normalize_eol_(fileread(tmp));
check(~isempty(strfind(raw, ['"line1' char(10) 'line2",1.000000'])), ...
    'LF field is quoted');
pass_('LF in field is quoted');

% ---------- 6. CR inside a field ----------
s = struct();
s.name  = {sprintf('a\rb')};
s.value = 1;
sov2csv(s, tmp);
raw = normalize_eol_(fileread(tmp));
check(~isempty(strfind(raw, ['"a' char(10) 'b",1.000000'])), ...
    'CR field is quoted');
pass_('CR in field is quoted');

% ---------- 7. empty string field ----------
s = struct();
s.name  = {''; 'x'};
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    ',1.000000'
    'x,2.000000'});
pass_('empty cell stays empty');

% ---------- 8. semicolon delimiter ----------
s = struct();
s.txt = {'a,b'; 'a;b'; 'a,b;c'};
s.n   = [1; 2; 3];
sov2csv(s, tmp, ';');
check_lines_(readlines_(tmp), { ...
    'txt;n'
    'a,b;1.000000'
    '"a;b";2.000000'
    '"a,b;c";3.000000'});
pass_('semicolon delimiter quotes only semicolons');

% ---------- 9. tab delimiter ----------
s = struct();
s.txt = {sprintf('a\tb'); 'plain'};
s.n   = [1; 2];
sov2csv(s, tmp, sprintf('\t'));
check_lines_(readlines_(tmp), { ...
    ['txt' char(9) 'n']
    ['"a' char(9) 'b"' char(9) '1.000000']
    ['plain' char(9) '2.000000']});
pass_('tab delimiter');

% ---------- 10. percent signs in data ----------
s = struct();
s.txt = {'100%'; 'a%b,c'};
s.n   = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'txt,n'
    '100%,1.000000'
    '"a%b,c",2.000000'});
pass_('percent signs do not break fprintf');

% ---------- 11. char-matrix text field ----------
s = struct();
s.name  = ['a '; 'bc'];   % 2x2 char matrix, row 1 padded
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    'a,1.000000'
    'bc,2.000000'});
pass_('char-matrix text field, deblanked, correct row count');

% ---------- 12. char matrix needing quoting ----------
s = struct();
s.name  = ['a,b'; 'c"d'];
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    '"a,b",1.000000'
    '"c""d",2.000000'});
pass_('char-matrix text field is quoted');

% ---------- 13. string-array text field ----------
s = struct();
s.name  = ["a,b"; "c"];
s.value = [1; 2];
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'name,value'
    '"a,b",1.000000'
    'c,2.000000'});
pass_('string-array text field');

% ---------- 14. numeric row vector + cell text ----------
s = struct();
s.x     = 1:5;                         % row vector
s.label = {'a'; 'b'; 'c'; 'd'; 'e'};
sov2csv(s, tmp);
check_lines_(readlines_(tmp), { ...
    'x,label'
    '1.000000,a'
    '2.000000,b'
    '3.000000,c'
    '4.000000,d'
    '5.000000,e'});
pass_('numeric row vector gives correct record count');

% ---------- 15. startfields reordering ----------
s = struct();
s.a = {'A'; 'B'};
s.b = [1; 2];
s.c = {'x'; 'y'};
sov2csv(s, tmp, ',', {'c', 'a'});
check_lines_(readlines_(tmp), { ...
    'c,a,b'
    'x,A,1.000000'
    'y,B,2.000000'});
pass_('startfields order, missing field appended');

% ---------- 16. extralines are written raw ----------
s = struct();
s.name = {'n'};
s.v    = 1;
sov2csv(s, tmp, ',', {}, {}, {'# note, with comma'; '# second'});
check_lines_(readlines_(tmp), { ...
    '# note, with comma'
    '# second'
    'name,v'
    'n,1.000000'});
pass_('extralines are raw preamble');

% ---------- 17. timestampflag ----------
s = struct();
s.name = {'n'};
s.v    = 1;
sov2csv(s, tmp, ',', {}, {}, {}, 1);
L = readlines_(tmp);
check(~isempty(regexp(L{1}, '^written .* calling ft = test_sov2csv wd= ', 'once')), ...
    'timestamp line shape');
check(strcmp(L{2}, 'name,v'), 'header after timestamp line');
pass_('timestampflag preamble');

fprintf('\nAll sov2csv tests passed.\n');
end

% =====================================================================
function pass_(name)
fprintf('PASS  %s\n', name);
end

function check(cond, msg)
if ~cond
    error('test_sov2csv:fail', '%s', msg);
end
end

function check_lines_(L, expected)
if ~isequal(L(:), expected(:))
    error('test_sov2csv:fail', ...
        'line mismatch\n  expected: %s\n  actual:   %s', ...
        strjoin(expected(:)', ' | '), strjoin(L(:)', ' | '));
end
end

function L = readlines_(fname)
raw = normalize_eol_(fileread(fname));
L = regexp(raw, '\n', 'split');
if ~isempty(L) && isempty(L{end})
    L(end) = [];
end
end

function s = normalize_eol_(s)
s = strrep(s, sprintf('\r\n'), sprintf('\n'));
s = strrep(s, sprintf('\r'), sprintf('\n'));
end

function delete_if_exists_(fname)
if exist(fname, 'file') == 2
    delete(fname);
end
end