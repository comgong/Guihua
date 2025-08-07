% ==== tabu_search.m ====
function [bestSol, bestObj] = tabu_search(tasks, sol0, obj0, M, Bmax, maxIter, tabuTenure, fixed)
    % 离散化时间点
    Tpoints = unique([ [tasks.s_dt], [tasks.e_dt] ]);
    Tpoints = sort(Tpoints);
    
    curSol = sol0; curObj = obj0;
    bestSol = sol0; bestObj = obj0;
    
    % 初始化禁忌表
    tabuList = {};
    tabuAge = [];
    
    for iter = 1:maxIter
        % 生成若干候选
        cand = repmat(curSol, 5, 1);
        moves = cell(5,1);
        objs  = inf(5,1);
        for k = 1:5
            [cand(k,:), moves{k}] = generate_neighbor(curSol, tasks, fixed);
            [objs(k), feas] = evaluate(cand(k,:), tasks, M, Bmax, Tpoints, fixed);
            % 如果不可行，就略微惩罚但仍可考虑
        end
        
        % 排序选最优非禁忌或者满足 Aspiration 条件
        [objs, order] = sort(objs);
        chosen = [];
        for idx = order'
            mv = moves{idx};
            isTabu = false;
            % 简单判断禁忌：类型一致且作用相同
            for j = 1:length(tabuList)
                if isequal(mv, tabuList{j})
                    isTabu = true; break;
                end
            end
            if ~isTabu || objs(idx) < bestObj
                chosen = idx; break;
            end
        end
        
        if isempty(chosen), break; end
        
        % 更新当前解
        curSol = cand(chosen,:);
        curObj = objs(chosen);
        
        % 更新禁忌表
        tabuList{end+1} = moves{chosen};
        tabuAge(end+1)  = 0;
        % 年龄加一并清除过期
        tabuAge = tabuAge + 1;
        keep = tabuAge < tabuTenure;
        tabuList = tabuList(keep);
        tabuAge  = tabuAge(keep);
        
        % 更新全局最优
        if curObj < bestObj
            bestSol = curSol;
            bestObj = curObj;
        end
    end
end
