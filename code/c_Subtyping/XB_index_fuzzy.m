function XB_index = XB_index_fuzzy(data, U, centers)
    k = size(centers, 1); 
    n = size(data, 1); 
    XB_index = 0;
    U = U';
    
    for i = 1:k
        ci = centers(i, :); 
        
        tightness = sum(sum(U(:,i).^2 .* sum((data - ci).^2, 2))); 
        temp = centers;
        temp(i,:) = [];
        separate = min(sum((temp - ci).^2, 2));
        XB_index = XB_index + tightness / separate;
    end
    
    
    XB_index = XB_index / n; 
end
