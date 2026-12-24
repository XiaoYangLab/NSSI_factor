function ci = ConcordanceIndex(W1, W2)
    for i = 1:size(W1,1)
        for j = 1:size(W1,1)
            dotProduct = dot(W1(i,:), W1(j,:));
            cosineSimilarity1(i,j) = dotProduct / (norm(W1(i,:)) * norm(W1(j,:)));
        end
    end
    cosineSimilarity1 = cosineSimilarity1 - diag(diag(cosineSimilarity1));
    
    for i = 1:size(W2,1)
        for j = 1:size(W2,1)
            dotProduct = dot(W2(i,:), W2(j,:));
            cosineSimilarity2(i,j) = dotProduct / (norm(W2(i,:)) * norm(W2(j,:)));
        end
    end
    cosineSimilarity2 = cosineSimilarity2 - diag(diag(cosineSimilarity2));

    diff_square = (cosineSimilarity1 - cosineSimilarity2).^2;
    mse = mean(diff_square(:));
    rmse = sqrt(mse);
    ci = 1 - rmse;
end



