% ==== evaluate.m ====
function [obj, feas] = evaluate(sol, tasks, M, Bmax, Tpoints, fixed)
    N = numel(sol);
    K = numel(Tpoints)-1;
    BWUsage = zeros(1, K);
    feas = true;
    
    % 1) 资源计算（同前：带宽 + 束数冲突按频点处理）
    for k = 1:K
        active = find(sol==1 & [tasks.s_dt] <= Tpoints(k) & [tasks.e_dt] > Tpoints(k));
        BWUsage(k) = sum([tasks(active).b]);
        if BWUsage(k) > Bmax
            feas = false;
        end
    end
    
    % 2) 强制执行 p==0 任务，否则重罚
    unserved0 = sum(([tasks.p]==0) & sol==0);
    penalty0 = 1000 * unserved0;
    
    % 3) 计算带权带宽利用率
    weights = (5 - [tasks.p]) / 5;
    util = mean(BWUsage / Bmax);
    weightedUtil = util * mean(weights(sol==1));
    
    obj = -weightedUtil + penalty0;
    if ~feas
        % 超限惩罚（同前）
        obj = obj + 0.01 * sum(max(0, BWUsage - Bmax));
    end
end