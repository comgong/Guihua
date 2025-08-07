function [rx] = beam2rx_demo(beam)
% 返回当前波束号对应的待选接收机通道序号
% 固定分组对应通道（此处为初始为分配）
beam_seg = beam2seg_demo(beam);
stastic_rx = seg2rx_sta_demo(beam_seg);
% 灵巧通道（此处为初始全可用）
flexible_rx = [51:60];
% 总共对应通道
rx = [stastic_rx, flexible_rx];
end

function seg = beam2seg_demo(beam)
% 波束分组
if ismember(beam, [1, 2, 3, 4, 5])
    seg = 1;
elseif ismember(beam, [6, 7, 8, 9, 51])
    seg = 2;
elseif ismember(beam, [10, 11, 12, 13, 52])
    seg = 3;
elseif ismember(beam, [14, 15, 16, 17, 18])
    seg = 4;
elseif ismember(beam, [19, 20, 21, 22, 53])
    seg = 5;
elseif ismember(beam, [23, 24, 25, 26, 54])
    seg = 6;
elseif ismember(beam, [27, 28, 29, 30, 31])
    seg = 7;
elseif ismember(beam, [32, 33, 34, 35, 55])
    seg = 8;
elseif ismember(beam, [36, 37, 38, 39, 56])
    seg = 9;
elseif ismember(beam, [40, 41, 42, 43, 44])
    seg = 10;
elseif ismember(beam, [45, 46, 47, 48, 57])
    seg = 11;
elseif ismember(beam, [49, 50, 58, 59, 60])
    seg = 12;
elseif ismember(beam, [61])
    seg = 13;
end
end

function stastic_rx = seg2rx_sta_demo(seg)
% 固定的波束与通道映射
switch seg
    case 1
        stastic_rx = [1, 2, 3, 4];
    case 2
        stastic_rx = [6, 7, 8, 9];
    case 3
        stastic_rx = [10, 11, 12, 13];
    case 4
        stastic_rx = [14, 15, 16, 17];
    case 5
        stastic_rx = [19, 20, 21, 22];
    case 6
        stastic_rx = [23, 24, 25, 26];
    case 7
        stastic_rx = [27, 28, 29, 30];
    case 8
        stastic_rx = [32, 33, 34, 35];
    case 9
        stastic_rx = [36, 37, 38, 39];
    case 10
        stastic_rx = [40, 41, 42, 43];
    case 11
        stastic_rx = [45, 46, 47, 48];
    case 12
        stastic_rx = [49, 50];
    case 13
        stastic_rx = 61;
end
end