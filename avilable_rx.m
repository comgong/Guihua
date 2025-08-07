function rx_a = avilable_rx(rx, rx_flag)

% 选择可用的通道
% rx_flag：通道占用情况
% rx：该波束的可选通道

idx = (rx_flag==false);
rx_a = rx(idx);

end