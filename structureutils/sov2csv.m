function sov2csv(a,filename,delimiter,startfields,excludefields,extralines,timestampflag)
%sov2csv - write a structure of vectors to a .csv file
%

% syntax:
%    sov2csv(a,filename,delimiter,startfields)
%
%    sov2csv(a,filename,delimiter,startfields,excludefields,extralines,timestampflag)
%
% timestampflag=1 will add a line about when file written, where, what code
% etc.
%  will also handle a vos (vector of structures)
%
% fixed with Deepseek in 2026

if nargin<2
    help(mfilename)
    return
end

if nargin<3 | isempty(delimiter)
    delimiter=',';
end
if nargin<4  | isempty(startfields)
    startfields=fieldnames(a);
end
if nargin<5 | isempty(excludefields)
    excludefields={};
end

if nargin<6 | isempty(extralines)
    extralines={};
end

if nargin<7 | isempty(timestampflag)
    timestampflag=0;
end

if ischar(extralines)
    extralines={extralines}; % want this to be a cell so don't have to think about it later
end

if numel(a) >1
    disp(['This appears to be a vector of structures (vos) not an sov.  attempting to convert.'])
    a=vos2sov(a);
end

allfieldnames=fieldnames(a);

% going to reorder the fields

listOfIdxExclude=[];
listOfIdxInclude=[];

c=0;
for j=1:numel(startfields);

    idx=strmatch(startfields{j},allfieldnames,'exact');

    %     if numel(idx)>1
    %         error('non unique field names')
    %     end

    if numel(idx)==0
        error('this field name not in structure');
    end

    %     if numel(idxExclude)>1
    %         error('non unique field names')
    %     end

    %  if isempty(idxExclude)
    c=c+1;
    fieldList(c)=idx;
    listOfIdxInclude(end+1)=idx;
    %   end
end

%% don't really care about the excluding part right now.
% %     idxExclude=strmatch(startfields{j},excludefields,'exact');
% %
% %     if numel(idxExclude)==1
% %         listOfIdxExclude(end+1)=idxExclude;
% %     end
% %
% % end
% %
clear isanumericalfield

missingIdx=setdiff(1:numel(allfieldnames),listOfIdxInclude);

for m=1:numel(missingIdx);
    listOfIdxInclude(end+1)=missingIdx(m);
end



fid=fopen(filename,'w');



if timestampflag>0

    stack=dbstack;
    if numel(stack)>=2
        name=stack(2).name;
    else
        name='no caller';
    end
    string=['written ' datestr(now) ' calling ft = ' name ' wd= ' pwd ];
    fprintf(fid,'%s\n',string);
end

for j=1:numel(extralines)
    fprintf(fid,'%s\n',extralines{j});
end


for m=1:(numel(listOfIdxInclude))

    fprintf(fid,'%s',sanitize_value(allfieldnames{listOfIdxInclude(m)}, delimiter));

    tempfield=getfield(a,allfieldnames{listOfIdxInclude(m)});

    isanumericalfield(m)= isnumeric(tempfield(1));

    if m<numel(listOfIdxInclude)
        fprintf(fid,delimiter);
    else
        fprintf(fid,'\n');
    end
end

firstfield=getfield(a,allfieldnames{listOfIdxInclude(1)});
if iscell(firstfield)
    nrows=numel(firstfield);        % cell of strings: one cell per record
elseif ischar(firstfield)
    nrows=size(firstfield,1);       % char matrix: one row per record
else
    nrows=numel(firstfield);        % numeric/other: one element per record
end

for j=1:nrows
    for m=1:numel(listOfIdxInclude)
        if m>1
            fprintf(fid,delimiter);
        end

        thisfield=getfield(a,allfieldnames{listOfIdxInclude(m)});

         if isanumericalfield(m)
            fprintf(fid,'%f',thisfield(j));
        elseif iscell(thisfield)
            fprintf(fid,'%s',sanitize_value(thisfield{j},delimiter));
        elseif ischar(thisfield)
            fprintf(fid,'%s',sanitize_value(deblank(thisfield(j,:)),delimiter));
        else
            fprintf(fid,'%s',sanitize_value(thisfield(j),delimiter));
        end
    end
    fprintf(fid,'\n');
end




function out = sanitize_value(value, delimiter)
%sanitize_value Make a text value safe for a CSV field
%   Quotes the value if it contains the delimiter, a double quote, or a
%   line break, and doubles any embedded double quotes.
% Based on RFC 4180 (standardization of CSV's)

if isstring(value)
    value = char(value);
elseif ~ischar(value)
    value = num2str(value);     % don't blow up on non-char cell contents
end

needsQuote = contains(value, delimiter) || ...
             contains(value, '"') || ...
             any(value == newline) || ...
             any(value == sprintf('\r'));

if needsQuote
    out = ['"' strrep(value, '"', '""') '"'];
else
    out = value;
end






