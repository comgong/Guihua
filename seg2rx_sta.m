function stastic_rx = seg2rx_sta(seg)
% 固定的波束与通道映射（60->48）
switch seg
    case 1
        stastic_rx = [1, 5, 9, 13];
    case 2
        stastic_rx = [2, 6, 10, 14];
    case 3
        stastic_rx = [3, 7, 11, 15];
    case 4
        stastic_rx = [4, 8, 12, 16];
    case 5
        stastic_rx = [17, 21, 25, 29];
    case 6
        stastic_rx = [18, 22, 26, 30];
    case 7
        stastic_rx = [19, 23, 27, 31];
    case 8
        stastic_rx = [20, 24, 28, 32];
    case 9
        stastic_rx = [33, 37, 41, 45];
    case 10
        stastic_rx = [34, 38, 42, 46];
    case 11
        stastic_rx = [35, 39, 43, 47];
    case 12
        stastic_rx = [36, 40, 44, 48];
    case 13
        stastic_rx = 61;
end
end