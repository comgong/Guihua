function [neighborSol, move] = generate_neighbor(curSol, tasks, fixed)
    % 只对非 fixed 位进行操作
    freeIdx = find(~fixed);
    neighborSol = curSol;
    move = [];
    
    p = rand;
    if p < 0.4
        % 删除：在 free 中随机移除
        idx1 = freeIdx(curSol(freeIdx)==1);
        if ~isempty(idx1)
            t = idx1(randi(numel(idx1)));
            neighborSol(t) = 0;
            move = struct('type','remove','t',t);
        end
        
    elseif p < 0.8
        % 添加：在 free 中随机添加
        idx0 = freeIdx(curSol(freeIdx)==0);
        if ~isempty(idx0)
            t = idx0(randi(numel(idx0)));
            neighborSol(t) = 1;
            move = struct('type','add','t',t);
        end
        
    else
        % 交换：在 free 中选
        idx1 = freeIdx(curSol(freeIdx)==1);
        idx0 = freeIdx(curSol(freeIdx)==0);
        if ~isempty(idx1) && ~isempty(idx0)
            t1 = idx1(randi(numel(idx1)));
            t0 = idx0(randi(numel(idx0)));
            neighborSol(t1) = 0;
            neighborSol(t0) = 1;
            move = struct('type','swap','t1',t1,'t2',t0);
        end
    end
    % fixed 部分保持为 1
    neighborSol(fixed) = 1;
end
