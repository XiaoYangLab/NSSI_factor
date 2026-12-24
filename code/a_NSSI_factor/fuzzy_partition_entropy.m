function partition_entropy = fuzzy_partition_entropy(U)
    
    U = U';
    num_clusters = size(U, 2); 
    num_samples = size(U, 1); 
    partition_entropy = 0;

    for i = 1:num_samples
        sample_membership = U(i, :); 
        sample_membership_normalized = sample_membership / sum(sample_membership); 
        partition_entropy = partition_entropy - sum(sample_membership_normalized .* log(sample_membership_normalized)); 
    end

    partition_entropy = partition_entropy / num_samples;
end
