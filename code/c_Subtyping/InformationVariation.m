function vi = InformationVariation(cluster1, cluster2)
    unique_clusters1 = unique(cluster1);
    unique_clusters2 = unique(cluster2);
    num_clusters1 = length(unique_clusters1);
    num_clusters2 = length(unique_clusters2);
    
    joint_distribution = zeros(num_clusters1, num_clusters2);
    n = length(cluster1);
    for i = 1:num_clusters1
        for j = 1:num_clusters2
            joint_distribution(i, j) = sum(cluster1 == unique_clusters1(i) & cluster2 == unique_clusters2(j)) / n;
        end
    end

    marginal_distribution1 = sum(joint_distribution, 2);
    marginal_distribution2 = sum(joint_distribution, 1);
    
    vi = 0;
    for i = 1:num_clusters1
        for j = 1:num_clusters2
            if joint_distribution(i, j) > 0
                vi = vi + joint_distribution(i, j) * log(joint_distribution(i, j) / (marginal_distribution1(i) * marginal_distribution2(j)));
            end
        end
    end
    vi = abs(vi);
end
