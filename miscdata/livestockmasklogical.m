function LogicalVector=livestockmasklogical

persistent LiveStockMaskVector

if isempty(LiveStockMaskVector)
    SystemGlobals
    Data=load([getenv('IONE_DATA_DIR') '/Livestock2000/livestock.mat']);
    Livestock=(Data.livestock2);
    LiveStockMaskVector=(Livestock>0);
end
LogicalVector=LiveStockMaskVector;

end

