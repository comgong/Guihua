function stastic_rx = seg2ptrx_sta(seg)
% 固定的波束与通道映射（60->48）
switch seg
    case 1
        stastic_rx = [1, 5];
    case 2
        stastic_rx = [2, 6];
    case 3
        stastic_rx = [3, 7];
    case 4
        stastic_rx = [4, 8];
    case 5
        stastic_rx = [17, 21];
    case 6
        stastic_rx = [18, 22];
    case 7
        stastic_rx = [19, 23];
    case 8
        stastic_rx = [20, 24];
    case 9
        stastic_rx = [33, 37];
    case 10
        stastic_rx = [34, 38];
    case 11
        stastic_rx = [35, 39];
    case 12
        stastic_rx = [36, 40];
    case 13
        stastic_rx = 61;
end
end