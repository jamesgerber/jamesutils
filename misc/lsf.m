function lsf(directory)
% lsf list only directories and symbolic links


if nargin==0
    if isunix
        unix(['ls -F | grep /']);
        unix(['ls -F | grep @']);
        %unix(['ls -lF | grep /']);
    end
else

    if isunix
        unix(['ls -F ' directory ' | grep /']);
        unix(['ls -F ' directory ' | grep @']);
    end

end

