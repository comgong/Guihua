function freq_segment = find_freq_segment(frequency)
    num = length(frequency);
    freq_segment = zeros(1, num);
    for i = 1:num
        freq_segment(i) = ceil((frequency(i)-220) / 60);
    end
end