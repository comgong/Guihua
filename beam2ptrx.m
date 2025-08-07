function [rx] = beam2ptrx(beam)
% 返回当前波束号对应的待选接收机通道序号
% 固定分组对应通道（此处为初始为分配）
beam_seg = beam2seg(beam);
stastic_rx = seg2ptrx_sta(beam_seg);
% 灵巧通道（此处为初始全可用）
flexible_rx = [49:56];
% 总共对应通道
rx = [stastic_rx, flexible_rx];
end

