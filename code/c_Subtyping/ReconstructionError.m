function re = ReconstructionError(W1,V1,W2,V2)
    rV1 = W1 * W1' * V1;
    rV2 = W2 * W2' * V2;
    wRE1 = abs(rV1 - V1);
    wRE2 = abs(rV2 - V2);
    oRE1 = abs(W2 * W2' * V1 - V1);
    oRE2 = abs(W1 * W1' * V2 - V2);
    diff_RE1 = sum(abs(oRE1 - wRE1));
    diff_RE2 = sum(abs(oRE2 - wRE2));   
    diff_re = mean(diff_RE1) + mean(diff_RE2);
    re = diff_re;
end