clear
clc
% 常规任务，存在时间约束下的资源分配
% 每天24小时刷新一次
data = readtable('Mission_new_123.xlsx');
tasks = table2struct(data);

% 载入拟观测信号的各项信息
frequency = data.Central_Freq;
freq_band = find_freq_segment(frequency)';
lon = data.Lon;
lat = data.Lat;
weight = data.Weight;
name = data.Name;
num = data.Num;
bandwidth = data.Bandwidth;
property = data.Property;

beam1 = [];
channels1 = [];
passthrough_channels1 = [];
for i=1:length(num)
    pos=[lon(i) lat(i)];  %目标所在位置的纬度  经度
    beam = 62 - judge_beam(pos);  % 所在波束的编号
    channels = beam2rx(beam); % 所在波束的可用通道
    passthrough_channels = beam2ptrx(beam); % 所在波束的可用透传通道
    beam1 = [beam1; beam];
    channels1 = [channels1; channels];
    passthrough_channels1 = [passthrough_channels1; passthrough_channels];
end

N = numel(tasks);
for i = 1:N
    tasks(i).s_dt = datetime(tasks(i).Start_time, 'InputFormat','yyyyMMdd HH:mm:ss');
    tasks(i).e_dt = datetime(tasks(i).End_time, 'InputFormat','yyyyMMdd HH:mm:ss');
    tasks(i).beam = beam1(i, :);
    tasks(i).channels = channels1(i, :);
    tasks(i).passthrough_channels = passthrough_channels1(i, :);
    tasks(i).freq_band = freq_band(i);
end

% 固定向量
fixed = ([tasks.Weight] == 0);

% 形成信号性质矩阵（name和channels1单独列出）
% signal_list = [beam1, bandwidth, freq_band, num, weight, property];

% 各速率和信号特性约束
max_rate_per_group = 1.5e9;
max_total_rate = 3e9;
max_bandwidth_per_channel = 60e6;
max_signal_per_channel = 18;

% 当前初始状态
% filepath = 'Resource_occupy.xlsx';
% [occupied_channels, occupied_freq, occupied_samp_rate, occupied_channels_per_beam, occupied_channels_property, occupied_freqdetect_channels] = steady_used_resources(filepath);

occupied_channels = zeros(60,18);
occupied_samp_rate = zeros(60, 18);
occupied_freq = zeros(60, 1);
occupied_channels_per_beam = cell(1, 60);
occupied_channels_property = zeros(60, 1); % 通道属性，0为空置、1为驻守、2为频扫、3为波扫
occupied_freqdetect_channels = cell(1, 60);
for j = 1:60
    occupied_freqdetect_channels{j}(1).subchannels = zeros(100, 18);
    occupied_freqdetect_channels{j}(1).freqs = zeros(100, 1);
    occupied_freqdetect_channels{j}(1).rates = zeros(100, 18);
end

% 优化算法超参数
max_iterations = 1000;
tabu_tenure = 100;

% 启发式初始化
[current_solution, signal_allocation, obj, arranged, BWUsage, TotalRateUsed, ...
    ChannelSignalCount, ChannelFreqBand, ChannelRate, ChannelBeamUsage, ChannelProperty, ...
    FreqDetectStatus, PtChannelUsage] = initialize_solution(tasks, max_signal_per_channel, ...
    max_rate_per_group, max_total_rate, occupied_channels, occupied_freq, ...
    occupied_samp_rate, occupied_channels_per_beam, occupied_channels_property, ...
    occupied_freqdetect_channels, fixed);

signal_allocation = sortrows(signal_allocation, 1);

% 优化搜索最优解
[bestObj, best_signal_allocation, bestSol] = tabu_search(tasks, max_signal_per_channel, ...
    max_rate_per_group, max_total_rate, max_iterations, tabu_tenure, current_solution, ...
    signal_allocation, fixed, obj, arranged, BWUsage, TotalRateUsed, ...
    ChannelSignalCount, ChannelFreqBand, ChannelRate, ChannelBeamUsage, ChannelProperty, ...
    FreqDetectStatus, PtChannelUsage);

best_signal_allocation = sortrows(best_signal_allocation, 1);
title = {'信号名称','序号','波束','通道号','子信道号','透传标志位','带宽', '中心频', '属性', '权重', '纬度', '经度', '起始时间', '终止时间', '接收机号', '接收机通道号'};

for kk = 1:length(best_signal_allocation)
    best_signal_allocation(kk, 9) = tasks(kk).Weight;
    best_signal_allocation(kk, 10) = tasks(kk).Lon;
    best_signal_allocation(kk, 11) = tasks(kk).Lat;
    best_signal_allocation(kk, 12) = tasks(kk).Lat;
    best_signal_allocation(kk, 13) = tasks(kk).Lat;
    best_signal_allocation(kk, 14) = ceil(best_signal_allocation(kk, 3) / 4);
    if mod(best_signal_allocation(kk, 3), 4) == 0 && best_signal_allocation(kk, 3) ~= 0
        best_signal_allocation(kk, 15) = 4;
    else
        best_signal_allocation(kk, 15) = mod(best_signal_allocation(kk, 3), 4);
    end
end

xlswrite('result.xlsx', best_signal_allocation, 1, 'B2');
xlswrite('result.xlsx', name, 1, 'A2');
xlswrite('result.xlsx', data.Start_time, 1, 'M2');
xlswrite('result.xlsx', data.End_time, 1, 'N2');
xlswrite('result.xlsx', title);


% 载入非全空初始状态
function [occupied_channels, occupied_freq, occupied_samp_rate, occupied_channels_per_beam, occupied_channels_property, occupied_freqdetect_channels] = steady_used_resources(filepath)
data = readtable(filepath);
flag = data.Subch_ava;
Samp_rate = data.Samp_rate;
Central_freq = data.Freq;
Beam_id = data.Beam;
Rx = data.Rx;
Ch = data.Ch;
Name = data.Mission;

occupied_ch = zeros(60,18);
occupied_samp_rate = zeros(60, 18);
occupied_freq = zeros(60, 1);
occupied_channels_per_beam = cell(1, 60);
occupied_channels_property = zeros(60, 1); % 通道属性，0为空置、1为驻守、2为频扫、3为波扫
occupied_freqdetect_channels = cell(1, 60);
for j = 1:60
    occupied_freqdetect_channels{j}(1).subchannels = zeros(100, 18);
    occupied_freqdetect_channels{j}(1).freqs = zeros(100, 1);
    occupied_freqdetect_channels{j}(1).rates = zeros(100, 18);
end

count = 1;
count1 = 1;
for i  = 1:length(flag)
    if flag(i) == 0 % 频扫
        occupied_ch((Rx(i) - 1) * 4 + Ch(i), :) = 0;
        occupied_samp_rate((Rx(i) - 1) * 4 + Ch(i), 1) = Samp_rate(i);
        occupied_freq((Rx(i) - 1) * 4 + Ch(i)) = Central_freq(i);
        occupied_channels_per_beam{Beam_id(i)} = [occupied_channels_per_beam{Beam_id(i)}, (Rx(i) - 1) * 4 + Ch(i)];
        occupied_channels_property((Rx(i) - 1) * 4 + Ch(i), :) = 2;
        if (strcmp(Name{i}, Name{i-1}) == 0 || i == 1)
            count1 = 1;
            count = 1;
            occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).subchannels(count1, count) = 1;
            occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).freqs(count1) = Central_freq(i);
            occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).rates(count1, count) = Samp_rate(i);
        elseif(strcmp(Name{i}, Name{i-1}) == 1) % 同一个频扫任务（认为同一个通道下的为一个任务）
            if Central_freq(i) == Central_freq(i - 1) % 同频段
                count = count + 1;
                occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).subchannels(count1, count) = 1;
                occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).rates(count1, count) = Samp_rate(i);
            else % 不同频段
                count1 = count1 + 1;
                occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).subchannels(count1, count) = 1;
                occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).freqs(count1) = Central_freq(i);
                occupied_freqdetect_channels{(Rx(i) - 1) * 4 + Ch(i)}(1).rates(count1, count) = Samp_rate(i);
            end
        end
    elseif flag(i) == 2   % 波扫
        occupied_ch((Rx(i) - 1) * 4 + Ch(i), :) = 0;
        occupied_samp_rate((Rx(i) - 1) * 4 + Ch(i), 1) = Samp_rate(i);
        occupied_freq((Rx(i) - 1) * 4 + Ch(i)) = Central_freq(i);
        occupied_channels_per_beam{Beam_id(i)} = [occupied_channels_per_beam{Beam_id(i)}, (Rx(i) - 1) * 4 + Ch(i)];
        occupied_channels_property((Rx(i) - 1) * 4 + Ch(i), :) = 3;
    elseif(strcmp(Name{i}, Name{i-1}) == 0 || i == 1) % 控守
            count = 1;
            occupied_ch((Rx(i) - 1) * 4 + Ch(i), count) = 1;
            occupied_samp_rate((Rx(i) - 1) * 4 + Ch(i), count) = Samp_rate(i);
            occupied_freq((Rx(i) - 1) * 4 + Ch(i)) = Central_freq(i);
            occupied_channels_per_beam{Beam_id(i)} = [occupied_channels_per_beam{Beam_id(i)}, (Rx(i) - 1) * 4 + Ch(i)];
            occupied_channels_property((Rx(i) - 1) * 4 + Ch(i), :) = 1;
        elseif(strcmp(Name{i}, Name{i-1}) == 1) % 同通道控守
            count = count + 1;
            occupied_ch((Rx(i) - 1) * 4 + Ch(i), count) = 1;
            occupied_samp_rate((Rx(i) - 1) * 4 + Ch(i), count) = Samp_rate(i);
            occupied_freq((Rx(i) - 1) * 4 + Ch(i)) = Central_freq(i);
            occupied_channels_per_beam{Beam_id(i)} = [occupied_channels_per_beam{Beam_id(i)}, (Rx(i) - 1) * 4 + Ch(i)];
            occupied_channels_property((Rx(i) - 1) * 4 + Ch(i), :) = 1;
    end
end
occupied_channels = occupied_ch;
end


% 启发式初始化
function [initial_solution, signal_allocation, obj, arranged, BWUsage, TotalRateUsed, ...
    ChannelSignalCount, ChannelFreqBand, ChannelRate, ChannelBeamUsage, ChannelProperty, ...
    FreqDetectStatus, PtChannelUsage] = initialize_solution(tasks, max_signal_per_channel, max_rate_per_group, max_total_rate, occupied_channels, occupied_freq, occupied_samp_rate, occupied_channels_per_beam, occupied_channels_property, occupied_freqdetect_channels, fixed)
num_beams = 60;
initial_solution = cell(1, num_beams);
% ChannelBeamUsage{time_idx} = occupied_channels_per_beam;
% used_channel_pt = cell(1, num_beams);
% ChannelSignalCount{time_idx} = occupied_channels;
% channel_freq_band1 = occupied_freq;
% ChannelRate{time_idx} =  occupied_samp_rate;
% ChannelProperty{time_idx} = occupied_channels_property;
% freqdetect_statues = occupied_freqdetect_channels;
% total_rate = 0;
signal_allocation = [];

% 基解：先选定所有优先级0的任务进行分配
arranged = fixed; % 任务分配矩阵
fixIdx = find(fixed);

N_tasks = length(tasks);
% 剩余的任务按按“带宽密度”或 EDF 排序
durations = seconds([tasks.e_dt] - [tasks.s_dt]);
score = [tasks.Bandwidth] ./ durations;    % 也可换成 1./tasks.p
remIdx = find(~fixed);
[~, ord] = sort(score(remIdx), 'ascend');
remIdx = remIdx(ord);

% 时间片构造
mint = min([tasks.s_dt]);
maxt = max([tasks.e_dt]);
Tpoints = mint : hours(1) : maxt;
K = numel(Tpoints)-1;

% 依据时间片，统计资源占用情况
BWUsage = cell(1, K);
TotalRateUsed = cell(1, K);
ChannelSignalCount = cell(1, K);
ChannelFreqBand = cell(1, K);
ChannelRate = cell(1, K);
ChannelBeamUsage = cell(1, K);
ChannelProperty = cell(1, K);
FreqDetectStatus = cell(1, K);
PtChannelUsage = cell(1, K);
TaskArrangeProperty = cell(1, K);

for mm = 1:K
    BWUsage{mm} = zeros(1, 60);
    TaskArrangeProperty{mm} = zeros(1, N_tasks); % 1为中心频超限，2为通道超限（18），3为频段超限，4为单通道速率限制，5为4通道组速率限制，6为总速率限制，7为波束通道不匹配
    TotalRateUsed{mm} = 0;
    ChannelSignalCount{mm} = occupied_channels;
    ChannelFreqBand{mm} = occupied_freq;
    ChannelRate{mm} = occupied_samp_rate;
    ChannelBeamUsage{mm} = occupied_channels_per_beam;
    ChannelProperty{mm} = occupied_channels_property;
    FreqDetectStatus{mm} = occupied_freqdetect_channels;
    PtChannelUsage{mm} = cell(1, num_beams);
end

% ChannelBeamUsage{time_idx} = occupied_channels_per_beam;
% used_channel_pt = cell(1, num_beams);
% ChannelSignalCount{time_idx} = occupied_channels;
% channel_freq_band1 = occupied_freq;
% ChannelRate{time_idx} =  occupied_samp_rate;
% ChannelProperty{time_idx} = occupied_channels_property;
% freqdetect_statues = occupied_freqdetect_channels;


% 先安排固定任务
for signal_idx = 1:length(fixIdx)
    % 载入当前任务各属性
    ti = find(Tpoints == tasks(fixIdx(signal_idx)).s_dt);
    tj = find(Tpoints == tasks(fixIdx(signal_idx)).e_dt) - 1;

    for time_idx = ti:tj
        sig_property = tasks(fixIdx(signal_idx)).Property;
        beam_idx = tasks(fixIdx(signal_idx)).beam;
        bandwidth = tasks(fixIdx(signal_idx)).Bandwidth;
        freq_band = tasks(fixIdx(signal_idx)).freq_band;
        num = tasks(fixIdx(signal_idx)).Num;
    
        rate = 16*bandwidth;
        sig_name = tasks(fixIdx(signal_idx)).Name;
    
        if sig_property == 1  % 常规控守
            rx_channel = tasks(fixIdx(signal_idx)).channels;
            pt_channel = tasks(fixIdx(signal_idx)).passthrough_channels;
            already_used_channel = [];
            not_avilable_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 2 || ChannelProperty{time_idx}(rx_channel(ii)) == 3
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                end
            end
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            
            for jj = 1:length(rx_channel_ava)
                if sum(ChannelSignalCount{time_idx}(rx_channel_ava(jj), :)) ~= 0
                    already_used_channel = [already_used_channel, rx_channel_ava(jj)];
                end
            end
            
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
    %         normal_channel = setdiff(rx_channel, pt_channel);
    
            reassigned_channel = [already_used_channel, not_used_channel];
            assigned = false;
            % 尝试分配正常通道
            for j = 1:length(reassigned_channel)
                ch = reassigned_channel(j);       
    
                % 通道内信号是否超出数量限制
                if sum(ChannelSignalCount{time_idx}(ch,:)) >= max_signal_per_channel
                    TaskArrangeProperty{time_idx}(num) = 2;
                    continue;                 
                end     
    
                % 频段约束
                if (sum(ChannelRate{time_idx}(ch,:)) ~= 0) && (ChannelFreqBand{time_idx}(ch) ~= freq_band)
                    TaskArrangeProperty{time_idx}(num) = 3;
                    continue;
                end
                % 计算当前通道已分配的带宽和速率
                current_bw1 = sum(ChannelRate{time_idx}(ch, :)) * 16;
    
                % 通道是否超出带宽限制，单通道速率限制
                if (sum(current_bw1 + rate)) > 60e6*16
                    TaskArrangeProperty{time_idx}(num) = 4;
                    continue;
                end
    
    
                % 检查4通道组的速率限制
                ch_group = floor((ch-1)/4) + 1;
                group_start = (ch_group-1)*4+1;
                group_end = min(group_start + 3, 60);  
                group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                if group_rate1 > max_rate_per_group
                    TaskArrangeProperty{time_idx}(num) = 5;
                    continue;
                end
    
                % 总速率是否超过限制
                if (TotalRateUsed{time_idx} + rate) > max_total_rate
                    TaskArrangeProperty{time_idx}(num) = 6;
                    continue;
                end
    
                % 检查该通道是否已被其他波束使用
                for b = 1:num_beams
                    if b ~= beam_idx && ismember(ch, ChannelBeamUsage{time_idx}{b})
%                         TaskArrangeProperty{time_idx}(num) = 7;
                        break;
                    end
                end
    
                if b ~= beam_idx && ismember(ch, ChannelBeamUsage{time_idx}{b})
                    TaskArrangeProperty{time_idx}(num) = 7;    
                    continue;
                end
    
                % 满足所有条件，分配信号到通道
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                num_count = sum(ChannelSignalCount{time_idx}(ch, :));
                ChannelSignalCount{time_idx}(ch, num_count+1) = 1;
    
                initial_solution{beam_idx}(end).sub_channel = sum(ChannelSignalCount{time_idx}(ch, :));
    
                ChannelRate{time_idx}(ch, num_count+1) = rate/16;
    
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + rate;

                ChannelFreqBand{time_idx}(ch) = freq_band;
    
                ChannelProperty{time_idx}(ch) = 1;

                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + bandwidth;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, sum(ChannelSignalCount{time_idx}(ch, :)), 0, bandwidth, freq_band, 1];
                    arranged(num) = 1;
                    break;                    
                end
            end
            if ~assigned && time_idx == tj
                % 透传信号，设置flag为1，通过特定的几个通道进行透传（只有其中6个可用) 
                not_avaliable_ch = [];
                for kk = 1:length(pt_channel)
                    for b = 1:num_beams
                        if ismember(pt_channel(kk), ChannelBeamUsage{time_idx}{b})
                            not_avaliable_ch = [not_avaliable_ch, pt_channel(kk)];
                            break;
                        end
                    end 
                end
                % 可用的透传通道
                avaliable_ptch = setdiff(pt_channel, not_avaliable_ch);
                
                if ~isempty(avaliable_ptch)
                    for mm = 1:length(avaliable_ptch)             
                        for bb = 1:num_beams
                            if bb ~= beam_idx && ismember(avaliable_ptch(mm), PtChannelUsage{time_idx}{bb})
                                break;
                            end
                        end
    
                        if bb ~= beam_idx && ismember(avaliable_ptch(mm), PtChannelUsage{time_idx}{bb})
                            continue;
                        end
    
                        ptch = avaliable_ptch(mm);
                        PtChannelUsage{time_idx}{beam_idx} = [PtChannelUsage{time_idx}{beam_idx}, ptch]; 
                        num_count = sum(ChannelSignalCount{time_idx}(ptch, :));
                        ChannelSignalCount{time_idx}(ptch, num_count+1) = 1;
                        break;
                    end
                else
                    ptch = 0;
                end
    
                if ptch
                    signal_allocation(end+1,:) = [num, beam_idx, ptch, sum(ChannelSignalCount{time_idx}(ptch,:)), 1, bandwidth, freq_band, 0];
                else
                    signal_allocation(end+1,:) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 0];                    
                end
                fprintf('Signal %d not assigned initially, the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));
                arranged(num) = 0;
            end
        elseif sig_property == 3 % 波扫
            rx_channel = tasks(fixIdx(signal_idx)).channels;
            not_avilable_channel = [];
            already_used_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 1 || ChannelProperty{time_idx}(rx_channel(ii))  == 2
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                elseif rx_channel(ii) < 49
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                elseif  ChannelProperty{time_idx}(rx_channel(ii))  == 3
                    already_used_channel = [already_used_channel, rx_channel(ii)];
                end
            end
            % 可用的信道，并将已被分配波扫属性的向前排序，形成可供分配信道序列
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
            reassigned_channel = [already_used_channel, not_used_channel];
            assigned = false;
            % 分配波扫信号
            for j = 1:length(reassigned_channel)
                ch = reassigned_channel(j);       
    
                % 通道内信号是否超出数量限制
                if sum(ChannelSignalCount{time_idx}(ch,:)) >= max_signal_per_channel
                    TaskArrangeProperty{time_idx}(num) = 2;
                    continue;
                end     
    
                % 频段约束
                if (sum(ChannelRate{time_idx}(ch,:)) ~= 0) && (ChannelFreqBand{time_idx}(ch) ~= freq_band)
                    TaskArrangeProperty{time_idx}(num) = 3;
                    continue;
                end
                % 计算当前通道已分配的带宽和速率
                current_bw1 = sum(ChannelRate{time_idx}(ch, :)) * 16;
    
                % 通道是否超出带宽限制，单通道速率限制
                if (sum(current_bw1 + rate)) > 60e6*16
                    TaskArrangeProperty{time_idx}(num) = 4;
                    continue;
                end
    
    
                % 检查4通道组的速率限制
                ch_group = floor((ch-1)/4) + 1;
                group_start = (ch_group-1)*4+1;
                group_end = min(group_start + 3, 60);  
                group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                if group_rate1 > max_rate_per_group
                    TaskArrangeProperty{time_idx}(num) = 5;
                    continue;
                end
    
                % 总速率是否超过限制
                if (TotalRateUsed{time_idx} + rate) > max_total_rate
                    TaskArrangeProperty{time_idx}(num) = 6;
                    continue;
                end
    
    
                % 满足所有条件，分配信号到通道
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                num_count = sum(ChannelSignalCount{time_idx}(ch, :));
                ChannelSignalCount{time_idx}(ch, num_count+1) = 1;
    
                initial_solution{beam_idx}(end).sub_channel = sum(ChannelSignalCount{time_idx}(ch, :));
    
                ChannelRate{time_idx}(ch, num_count+1) = rate/16;
    
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + rate;
                ChannelFreqBand{time_idx}(ch) = freq_band;
    
                ChannelProperty{time_idx}(ch) = 3;

                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + bandwidth;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, sum(ChannelSignalCount{time_idx}(ch, :)), 0, bandwidth, freq_band, 3];
                    arranged(num) = 1;
                    break;                    
                end                   
            end
            if ~assigned && time_idx == tj
                signal_allocation(end+1, :) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 3];
                fprintf('Signal %d not assigned initially, the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));
                arranged(num) = 0;
            end
        elseif sig_property == 2
            rx_channel = tasks(fixIdx(signal_idx)).channels;
            not_avilable_channel = [];
            already_used_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 1 || ChannelProperty{time_idx}(rx_channel(ii)) == 3
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                end
            end
            % 可用的信道，选择已分配2号属性的信道或者第一个非灵活通道
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            % 已分配2号属性的信道
            for jj = 1:length(rx_channel_ava)
                if ChannelProperty{time_idx}(rx_channel_ava(jj)) == 2
                    already_used_channel = [already_used_channel, rx_channel_ava(jj)];
                end
            end
            % 第一个未占用通道
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
            assigned = false;
    
            if isempty(not_used_channel) || time_idx == tj
                signal_allocation(end+1,:) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 0];
                TaskArrangeProperty{time_idx}(num) = 8;
                fprintf('Signal %d not assigned initially, the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));
                arranged(num) = 0;
                break;
            end
            
            % 选取用于频扫的通道
            if ~isempty(already_used_channel)
                ch = already_used_channel(1);
            else
                ch = not_used_channel(1);
            end
            
            subchannels_statues = FreqDetectStatus{time_idx}{ch}(1).subchannels;
            freq_statues = FreqDetectStatus{time_idx}{ch}(1).freqs;
            rates_statues = FreqDetectStatus{time_idx}{ch}(1).rates;
            
            num_idx = find(freq_statues == freq_band);
            
            flag = 0; % 是否开辟新序号的标志位
            if isempty(num_idx)
                flag = 1;
            else
                % 序号是否超过18路信号
                current_idx = 0;
                for  ll = 1:length(num_idx)
                    if sum(subchannels_statues(num_idx(ll), :)) < 18
                        current_idx = num_idx(ll);
                        break;
                    end
                end
                if current_idx == 0
                    flag = 1;
%                     TaskArrangeProperty{time_idx}(num) = 2;
                end
                % 序号内带宽约束
                if flag == 0
                    % 计算当前通道已分配的带宽和速率
                    current_bw1 = sum(rates_statues(current_idx, :)) * 16;
                    % 通道是否超出带宽限制，单通道速率限制
                    if (sum(current_bw1 + rate)) > 60e6*16
%                         TaskArrangeProperty{time_idx}(num) = 4;
                        flag = 1;
                    end
                    
                    % 检查4通道组的速率限制
                    ch_group = floor((ch-1)/4) + 1;
                    group_start = (ch_group-1)*4+1;
                    group_end = min(group_start + 3, 60);  
                    group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                    if group_rate1 > max_rate_per_group
                        flag = 1;
%                         TaskArrangeProperty{time_idx}(num) = 5;
                    end
                    
                     % 总速率是否超过限制
                    if (TotalRateUsed{time_idx} + rate) > max_total_rate
                        flag = 1;
%                         TaskArrangeProperty{time_idx}(num) = 6;
                    end
                end
            end
    
           if flag == 0
                % 满足所有条件，分配信号到已有序号
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                
                num_count = sum(subchannels_statues(current_idx, :));
                FreqDetectStatus{time_idx}{ch}(1).subchannels(current_idx, num_count +1) = 1;
                FreqDetectStatus{time_idx}{ch}(1).rates(current_idx, num_count+1) = rate/16;
    
                initial_solution{beam_idx}(end).sub_channel = 0;
                
                maxrate = max(sum(FreqDetectStatus{time_idx}{ch}(1).rates, 2));
                
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + maxrate;
                ChannelProperty{time_idx}(ch) = 2;

                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + maxrate / 16;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, 0, 0, bandwidth, freq_band, 2];
                    arranged(num) = 1;
                    continue;
                end
           else
               % flag = 1, 需要开辟新的序号
               for mm = 1:100
                   if freq_statues(mm) == 0
                       newcount = mm;
                       break;
                   end
               end
                % 满足所有条件，分配信号到已有序号
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                
                num_count = 0;
                FreqDetectStatus{time_idx}{ch}(1).subchannels(newcount, num_count + 1) = 1;
                FreqDetectStatus{time_idx}{ch}(1).rates(newcount, num_count+1) = rate/16;
                FreqDetectStatus{time_idx}{ch}(1).freqs(newcount) = freq_band;
    
                initial_solution{beam_idx}(end).sub_channel = 0;
                
                maxrate = max(sum(FreqDetectStatus{time_idx}{ch}(1).rates, 2));
                
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + maxrate;
                ChannelProperty{time_idx}(ch) = 2;

                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + maxrate / 16;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, 0, 0, bandwidth, freq_band, 2];
                    arranged(num) = 1;
                    continue;
                end
           end
        end
    end
end

% 再安排剩余任务
% 分配信号到可用通道，依据任务不同属性，分配不同资源
for signal_idx=1:length(remIdx)
    % 载入当前任务各属性
    ti = find(Tpoints == tasks(remIdx(signal_idx)).s_dt);
    tj = find(Tpoints == tasks(remIdx(signal_idx)).e_dt) - 1;

    for time_idx = ti:tj
        sig_property = tasks(remIdx(signal_idx)).Property;
        beam_idx = tasks(remIdx(signal_idx)).beam;
        bandwidth = tasks(remIdx(signal_idx)).Bandwidth;
        freq_band = tasks(remIdx(signal_idx)).freq_band;
        num = tasks(remIdx(signal_idx)).Num;
        weight = tasks(remIdx(signal_idx)).Weight;

        rate = 16*bandwidth;
        sig_name = tasks(remIdx(signal_idx)).Name;
        
        if sig_property == 1  %常规控守
            rx_channel = tasks(remIdx(signal_idx)).channels;
            pt_channel = tasks(remIdx(signal_idx)).passthrough_channels;
            already_used_channel = [];
            not_avilable_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 2 || ChannelProperty{time_idx}(rx_channel(ii)) == 3
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                end
            end
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            
            for jj = 1:length(rx_channel_ava)
                if sum(ChannelSignalCount{time_idx}(rx_channel_ava(jj), :)) ~= 0
                    already_used_channel = [already_used_channel, rx_channel_ava(jj)];
                end
            end
            
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
    %         normal_channel = setdiff(rx_channel, pt_channel);
    
            reassigned_channel = [already_used_channel, not_used_channel];
            assigned = false;
            % 尝试分配正常通道
            for j = 1:length(reassigned_channel)
                ch = reassigned_channel(j);       
    
                % 通道内信号是否超出数量限制
                if sum(ChannelSignalCount{time_idx}(ch,:)) >= max_signal_per_channel
                    TaskArrangeProperty{time_idx}(num) = 2;
                    continue;
                end     
    
                % 频段约束
                if (sum(ChannelRate{time_idx}(ch,:)) ~= 0) && (ChannelFreqBand{time_idx}(ch) ~= freq_band)
                    TaskArrangeProperty{time_idx}(num) = 3;
                    continue;
                end
                % 计算当前通道已分配的带宽和速率
                current_bw1 = sum(ChannelRate{time_idx}(ch, :)) * 16;
    
                % 通道是否超出带宽限制，单通道速率限制
                if (sum(current_bw1 + rate)) > 60e6*16
                    TaskArrangeProperty{time_idx}(num) = 4;
                    continue;
                end
    
    
                % 检查4通道组的速率限制
                ch_group = floor((ch-1)/4) + 1;
                group_start = (ch_group-1)*4+1;
                group_end = min(group_start + 3, 60);  
                group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                if group_rate1 > max_rate_per_group
                    TaskArrangeProperty{time_idx}(num) = 5;
                    continue;
                end
    
                % 总速率是否超过限制
                if (TotalRateUsed{time_idx} + rate) > max_total_rate
                    TaskArrangeProperty{time_idx}(num) = 6;
                    continue;
                end
    
                % 检查该通道是否已被其他波束使用
                for b = 1:num_beams
                    if b ~= beam_idx && ismember(ch, ChannelBeamUsage{time_idx}{b})
                        break;
                    end
                end
    
                if b ~= beam_idx && ismember(ch, ChannelBeamUsage{time_idx}{b})
                    TaskArrangeProperty{time_idx}(num) = 7;    
                    continue;
                end
    
                % 满足所有条件，分配信号到通道
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                num_count = sum(ChannelSignalCount{time_idx}(ch, :));
                ChannelSignalCount{time_idx}(ch, num_count+1) = 1;
    
                initial_solution{beam_idx}(end).sub_channel = sum(ChannelSignalCount{time_idx}(ch, :));
    
                ChannelRate{time_idx}(ch, num_count+1) = rate/16;
    
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + rate;
                ChannelFreqBand{time_idx}(ch) = freq_band;
    
                ChannelProperty{time_idx}(ch) = 1;
    
                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + bandwidth;
    
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, sum(ChannelSignalCount{time_idx}(ch, :)), 0, bandwidth, freq_band, 1];
                    arranged(num) = 1;
                    break;
                end
            end
            if ~assigned && time_idx == tj
                % 透传信号，设置flag为1，通过特定的几个通道进行透传（只有其中6个可用) 
                not_avaliable_ch = [];
                for kk = 1:length(pt_channel)
                    for b = 1:num_beams
                        if ismember(pt_channel(kk), ChannelBeamUsage{time_idx}{b})
                            not_avaliable_ch = [not_avaliable_ch, pt_channel(kk)];
                            break;
                        end
                    end 
                end
                % 可用的透传通道
                avaliable_ptch = setdiff(pt_channel, not_avaliable_ch);
                
                if ~isempty(avaliable_ptch)
                    for mm = 1:length(avaliable_ptch)             
                        for bb = 1:num_beams
                            if bb ~= beam_idx && ismember(avaliable_ptch(mm), PtChannelUsage{time_idx}{bb})
                                break;
                            end
                        end
    
                        if bb ~= beam_idx && ismember(avaliable_ptch(mm), PtChannelUsage{time_idx}{bb})
                            continue;
                        end
    
                        ptch = avaliable_ptch(mm);
                        PtChannelUsage{time_idx}{beam_idx} = [PtChannelUsage{time_idx}{beam_idx}, ptch]; 
                        num_count = sum(ChannelSignalCount{time_idx}(ptch, :));
                        ChannelSignalCount{time_idx}(ptch, num_count+1) = 1;
                        break;
                    end
                else
                    ptch = 0;
                end
    
                if ptch
                    signal_allocation(end+1,:) = [num, beam_idx, ptch, sum(ChannelSignalCount{time_idx}(ptch,:)), 1, bandwidth, freq_band, 0];
                else
                    signal_allocation(end+1,:) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 0];
                end
                arranged(num) = 0;
                fprintf('Signal %d not assigned initially, the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));
            end
        elseif sig_property == 3 % 波扫
            rx_channel = tasks(remIdx(signal_idx)).channels;
            not_avilable_channel = [];
            already_used_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 1 || ChannelProperty{time_idx}(rx_channel(ii))  == 2
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                elseif rx_channel(ii) < 49
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                elseif  ChannelProperty{time_idx}(rx_channel(ii))  == 3
                    already_used_channel = [already_used_channel, rx_channel(ii)];
                end
            end
            % 可用的信道，并将已被分配波扫属性的向前排序，形成可供分配信道序列
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
            reassigned_channel = [already_used_channel, not_used_channel];
            assigned = false;
            % 分配波扫信号
            for j = 1:length(reassigned_channel)
                ch = reassigned_channel(j);       
    
                % 通道内信号是否超出数量限制
                if sum(ChannelSignalCount{time_idx}(ch,:)) >= max_signal_per_channel
                    TaskArrangeProperty{time_idx}(num) = 2;
                    continue;
                end     
    
                % 频段约束
                if (sum(ChannelRate{time_idx}(ch,:)) ~= 0) && (ChannelFreqBand{time_idx}(ch) ~= freq_band)
                    TaskArrangeProperty{time_idx}(num) = 3;
                    continue;
                end
                % 计算当前通道已分配的带宽和速率
                current_bw1 = sum(ChannelRate{time_idx}(ch, :)) * 16;
    
                % 通道是否超出带宽限制，单通道速率限制
                if (sum(current_bw1 + rate)) > 60e6*16
                    TaskArrangeProperty{time_idx}(num) = 4;
                    continue;
                end
    
    
                % 检查4通道组的速率限制
                ch_group = floor((ch-1)/4) + 1;
                group_start = (ch_group-1)*4+1;
                group_end = min(group_start + 3, 60);  
                group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                if group_rate1 > max_rate_per_group
                    TaskArrangeProperty{time_idx}(num) = 5;
                    continue;
                end
    
                % 总速率是否超过限制
                if (TotalRateUsed{time_idx} + rate) > max_total_rate
                    TaskArrangeProperty{time_idx}(num) = 6;
                    continue;
                end
    
    
                % 满足所有条件，分配信号到通道
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                num_count = sum(ChannelSignalCount{time_idx}(ch, :));
                ChannelSignalCount{time_idx}(ch, num_count+1) = 1;
    
                initial_solution{beam_idx}(end).sub_channel = sum(ChannelSignalCount{time_idx}(ch, :));
    
                ChannelRate{time_idx}(ch, num_count+1) = rate/16;
    
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + rate;
                ChannelFreqBand{time_idx}(ch) = freq_band;
    
                ChannelProperty{time_idx}(ch) = 3;
    
                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + bandwidth;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, sum(ChannelSignalCount{time_idx}(ch, :)), 0, bandwidth, freq_band, 3];
                    arranged(num) = 1;
                    break;    
                end
            end
            if ~assigned && time_idx == tj
                signal_allocation(end+1, :) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 3];
                arranged(num) = 0;
                fprintf('Signal %d not assigned initially ,the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));       
            end
        elseif sig_property == 2
            rx_channel = tasks(remIdx(signal_idx)).channels;
            not_avilable_channel = [];
            already_used_channel = [];
            for ii = 1:length(rx_channel)
                if ChannelProperty{time_idx}(rx_channel(ii)) == 1 || ChannelProperty{time_idx}(rx_channel(ii)) == 3
                    not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                end
            end
            % 可用的信道，选择已分配2号属性的信道或者第一个非灵活通道
            rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
            % 已分配2号属性的信道
            for jj = 1:length(rx_channel_ava)
                if ChannelProperty{time_idx}(rx_channel_ava(jj)) == 2
                    already_used_channel = [already_used_channel, rx_channel_ava(jj)];
                end
            end
    
            % 第一个未占用通道
            not_used_channel = setdiff(rx_channel_ava, already_used_channel);
            assigned = false;
            
            if isempty(not_used_channel) || time_idx == tj
                signal_allocation(end+1,:) = [num, beam_idx, 0, 0, 1, bandwidth, freq_band, 0];
                arranged(num) = 0;
                TaskArrangeProperty{time_idx}(num) = 8;
                fprintf('Signal %d not assigned initially, the reason is %d.\n', num, TaskArrangeProperty{time_idx}(num));
                break;
            end
    
            % 选取用于频扫的通道
            if ~isempty(already_used_channel)
                ch = already_used_channel(1);
            else
                ch = not_used_channel(1);
            end
            
            subchannels_statues = FreqDetectStatus{time_idx}{ch}(1).subchannels;
            freq_statues = FreqDetectStatus{time_idx}{ch}(1).freqs;
            rates_statues = FreqDetectStatus{time_idx}{ch}(1).rates;
            
            num_idx = find(freq_statues == freq_band);
            
            flag = 0; % 是否开辟新序号的标志位
            if isempty(num_idx)
                flag = 1;
            else
                % 序号是否超过18路信号
                current_idx = 0;
                for  ll = 1:length(num_idx)
                    if sum(subchannels_statues(num_idx(ll), :)) < 18
                        current_idx = num_idx(ll);
                        break;
                    end
                end
                if current_idx == 0
                    flag = 1;
                end
                % 序号内带宽约束
                if flag == 0
                    % 计算当前通道已分配的带宽和速率
                    current_bw1 = sum(rates_statues(current_idx, :)) * 16;
                    % 通道是否超出带宽限制，单通道速率限制
                    if (sum(current_bw1 + rate)) > 60e6*16
                        flag = 1;
                    end
                    
                    % 检查4通道组的速率限制
                    ch_group = floor((ch-1)/4) + 1;
                    group_start = (ch_group-1)*4+1;
                    group_end = min(group_start + 3, 60);  
                    group_rate1 = sum(sum(ChannelRate{time_idx}(group_start:group_end, :))) + rate;
    
                    if group_rate1 > max_rate_per_group
                        flag = 1;
                    end
                    
                     % 总速率是否超过限制
                    if (TotalRateUsed{time_idx} + rate) > max_total_rate
                        flag = 1;
                    end
                end
            end
    
           if flag == 0
                % 满足所有条件，分配信号到已有序号
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                
                num_count = sum(subchannels_statues(current_idx, :));
                FreqDetectStatus{time_idx}{ch}(1).subchannels(current_idx, num_count +1) = 1;
                FreqDetectStatus{time_idx}{ch}(1).rates(current_idx, num_count+1) = rate/16;
    
                initial_solution{beam_idx}(end).sub_channel = 0;
                
                maxrate = max(sum(FreqDetectStatus{time_idx}{ch}(1).rates, 2));
                
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + maxrate;
                ChannelProperty{time_idx}(ch) = 2;
    
                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + maxrate / 16;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, 0, 0, bandwidth, freq_band, 2];
                    arranged(num) = 1;
                    continue;
                end
           else
               % flag = 1, 需要开辟新的序号
               for mm = 1:100
                   if freq_statues(mm) == 0
                       newcount = mm;
                       break;
                   end
               end
                % 满足所有条件，分配信号到已有序号
                initial_solution{beam_idx}(end+1).channel = ch;
                initial_solution{beam_idx}(end).bandwidth = bandwidth;
                initial_solution{beam_idx}(end).num = num;
                initial_solution{beam_idx}(end).freq_band = freq_band;
                initial_solution{beam_idx}(end).name = sig_name;
    
                assigned = true;
                ChannelBeamUsage{time_idx}{beam_idx} = [ChannelBeamUsage{time_idx}{beam_idx}, ch];
    
                
                num_count = 0;
                FreqDetectStatus{time_idx}{ch}(1).subchannels(newcount, num_count + 1) = 1;
                FreqDetectStatus{time_idx}{ch}(1).rates(newcount, num_count+1) = rate/16;
                FreqDetectStatus{time_idx}{ch}(1).freqs(newcount) = freq_band;
    
                initial_solution{beam_idx}(end).sub_channel = 0;
                
                maxrate = max(sum(FreqDetectStatus{time_idx}{ch}(1).rates, 2));
                
                TotalRateUsed{time_idx} = TotalRateUsed{time_idx} + maxrate;
                ChannelProperty{time_idx}(ch) = 2;
    
                BWUsage{time_idx}(ch) = BWUsage{time_idx}(ch) + maxrate / 16;
                % 记录分配位置
                if time_idx == tj
                    signal_allocation(end+1, :) = [num, beam_idx, ch, 0, 0, bandwidth, freq_band, 2];
                    arranged(num) = 1;
                    continue;
                end
           end
        end 
    end
end

% 目标函数：加权带宽利用率
% 计算带权带宽利用率：优先级越高权重越大
weights = (5 - [tasks.Weight]) / 5;      % p=0→1.0, p=4→0.2
for idx1 = 1:length(BWUsage)
    daikuanhe(idx1) = sum(BWUsage{idx1});
end
util = mean(daikuanhe / 60e6);
obj = - (util * mean(weights(arranged==1)));

% % 目标函数：加权信号分配（最大加权信号数）
% weights = (5 - [tasks.Weight]) / 5;   
% obj = - mean(weights(arranged==1));

% 目标函数：最多剩余资源数
% 待完善

end
        
function [bestObj, best_signal_allocation, bestSol] = tabu_search(tasks, ...
    max_signal_per_channel, max_rate_per_group, max_total_rate, max_iterations, ...
    tabu_tenure, current_solution, current_allocation, fixed, obj0, sol0, ...
    BWUsage, TotalRateUsed, ...
    ChannelSignalCount, ChannelFreqBand, ChannelRate, ChannelBeamUsage, ChannelProperty, ...
    FreqDetectStatus, PtChannelUsage)
    % 离散时间片构造
    mint = min([tasks.s_dt]);
    maxt = max([tasks.e_dt]);
    Tpoints = mint : hours(1) : maxt;
    
    % 初始化代价函数
    curSol = sol0; curObj = obj0; curAllocate = current_allocation;
    bestSol = sol0; bestObj = obj0; best_signal_allocation = current_allocation;

    % 初始化禁忌表
    tabuList = {};
    tabuAge = [];

    for iter = 1:max_iterations
        % 生成若干候选（5-10个）
        cand = cell(1, 10);
        for mm = 1:10
            cand{mm} = current_allocation;
        end
%         cand = repmat(current_allocation, 5, 1);
        moves = cell(10,1);
        objs  = inf(10,1);
        for k = 1:10
            [cand{k}, moves{k}, resource_statues] = generate_neighbor(curSol, tasks, Tpoints, fixed, current_allocation, ...
                 BWUsage, TotalRateUsed, ChannelSignalCount, ChannelFreqBand, ...
                 ChannelRate, ChannelBeamUsage, ChannelProperty, FreqDetectStatus, PtChannelUsage);
            [objs(k), feas] = evaluate(cand{k}, tasks, max_signal_per_channel, max_rate_per_group, ...
                max_total_rate, max_iterations, Tpoints, fixed, resource_statues);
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
        curSol = cand{chosen};
        curObj = objs(chosen);
        
        % 更新禁忌表
        tabuList{end+1} = moves{chosen};
        tabuAge(end+1)  = 0;
        % 年龄加一并清除过期
        tabuAge = tabuAge + 1;
        keep = tabuAge < tabu_tenure;
        tabuList = tabuList(keep);
        tabuAge  = tabuAge(keep);
        
        % 更新全局最优
        if curObj < bestObj
            bestSol = curSol;
            bestObj = curObj;
        end
    end
end


function [neighborSol, move, resource_statues] = generate_neighbor(curSol, tasks, Tpoints, ...
    fixed, allocation, BWUsage, TotalRateUsed, ChannelSignalCount, ChannelFreqBand, ChannelRate, ChannelBeamUsage, ChannelProperty, ...
    FreqDetectStatus, PtChannelUsage)
    % 只对非 fixed 位进行操作
    freeIdx = find(~fixed);
    neighborSol = allocation;
    move = [];
    
    p = rand;
    if p < 0.4
        % 删除：在 free 中随机移除
        idx1 = freeIdx(allocation(freeIdx, 8)==1);
        if ~isempty(idx1)
            t = idx1(randi(numel(idx1)));
            neighborSol(t, 3) = 0;
            neighborSol(t, 4) = 0;
            neighborSol(t, 5) = 1;
            neighborSol(t, 8) = 0;
            move = struct('type','remove','t',t);
        end
        
    elseif p < 0.8
        % 添加：在 free 中随机添加
        idx0 = freeIdx(curSol(freeIdx)==0 & ([tasks(freeIdx).Property] == 1));
        if ~isempty(idx0)
            t = idx0(randi(numel(idx0)));
            ti = find(Tpoints == tasks(t).s_dt);
            tj = find(Tpoints == tasks(t).e_dt) - 1;
            sig_property = tasks(t).Property;
            beam_idx = tasks(t).beam;
            bandwidth = tasks(t).Bandwidth;
            freq_band = tasks(t).freq_band;
            num = tasks(t).Num;
            rx_channel = tasks(t).channels;
            already_used_channel = [];
            not_avilable_channel = [];
            for time_idx = tj:tj
                for ii = 1:length(rx_channel)
                    if ChannelProperty{time_idx}(rx_channel(ii)) == 2 || ChannelProperty{time_idx}(rx_channel(ii)) == 3
                        not_avilable_channel = [not_avilable_channel, rx_channel(ii)];
                    end
                end
                rx_channel_ava = setdiff(rx_channel, not_avilable_channel);
                
                for jj = 1:length(rx_channel_ava)
                    if sum(ChannelSignalCount{time_idx}(rx_channel_ava(jj), :)) ~= 0
                        already_used_channel = [already_used_channel, rx_channel_ava(jj)];
                    end
                end            
                not_used_channel = setdiff(rx_channel_ava, already_used_channel);
        
                reassigned_channel = [already_used_channel, not_used_channel];
    
                ch = reassigned_channel(randi(numel(reassigned_channel)));
                count = ChannelSignalCount{time_idx}(ch) + 1;

                if time_idx == tj
                    neighborSol(t, 3) = ch;
                    neighborSol(t, 4) = count;
                    neighborSol(t, 5) = 0;
                    neighborSol(t, 8) = 1;
                    move = struct('type','add','t',t);
                end
            end
        end        
    else
        % 交换：在 free 中选
        idx1 = freeIdx(allocation(freeIdx, 8)==1);
        idx0 = freeIdx(curSol(freeIdx)==0);
        if ~isempty(idx1) && ~isempty(idx0)
            t1 = idx1(randi(numel(idx1)));
            t0 = idx0(randi(numel(idx0)));
            
            temp1 = neighborSol(t1, 3);
            temp2 = neighborSol(t1, 4);
            temp3 = neighborSol(t1, 5);
            temp4 = neighborSol(t1, 8);
            
            neighborSol(t1, 3) = neighborSol(t0, 3);
            neighborSol(t1, 4) = neighborSol(t0, 4);
            neighborSol(t1, 5) = neighborSol(t0, 5);
            neighborSol(t1, 8) = neighborSol(t0, 8);

            neighborSol(t0, 3) = temp1;
            neighborSol(t0, 4) = temp2;
            neighborSol(t0, 5) = temp3;
            neighborSol(t0, 8) = temp4;

            move = struct('type','swap','t1',t1,'t2',t0);
        end
    end
    resource_statues = cell(1, 9);
    resource_statues{1} = BWUsage;
    resource_statues{2} = TotalRateUsed;
    resource_statues{3} = ChannelSignalCount;
    resource_statues{4} = ChannelFreqBand;
    resource_statues{5} = ChannelRate;
    resource_statues{6} = ChannelBeamUsage;
    resource_statues{7} = ChannelProperty;
    resource_statues{8} = FreqDetectStatus;
    resource_statues{9} = PtChannelUsage;
end

function [obj, feas] = evaluate(sol, tasks, max_signal_per_channel, max_rate_per_group, ...
                max_total_rate, max_iterations, Tpoints, fixed, resource_statues)
    
    N = size(sol, 1);
    K = numel(Tpoints)-1;
    
    feas = true;
    
    % 1) 资源计算（同前：带宽 + 束数冲突按频点处理） 
    % 仿照初始化中，判定资源占用状况，不过本次是判断新改动的是否有问题
    for k = 1:K
        active = sol(((sol(:, 5)==0)' & [tasks.s_dt] <= Tpoints(k) & [tasks.e_dt] > Tpoints(k)), 1);
        
        for ii = 1:size(active)
            if sum(resource_statues{3}{k}(sol(active(ii), 3),:)) >= max_signal_per_channel
                feas = false;
            end     
    
            % 频段约束
            freq_band = tasks(active(ii)).freq_band;
            if (sum(resource_statues{5}{k}(sol(active(ii), 3),:)) ~= 0) && (resource_statues{4}{k}(sol(active(ii), 3)) ~= freq_band)
                feas = false;
            end
            % 计算当前通道已分配的带宽和速率
            current_bw1 = sum(resource_statues{5}{k}(sol(active(ii), 3), :)) * 16;
            rate = 16*tasks(active(ii)).Bandwidth;
            % 通道是否超出带宽限制，单通道速率限制
            if (sum(current_bw1 + rate)) > 60e6*16
                feas = false;
            end

            % 检查4通道组的速率限制
            ch_group = floor((sol(active(ii), 3)-1)/4) + 1;
            group_start = (ch_group-1)*4+1;
            group_end = min(group_start + 3, 60);  
            group_rate1 = sum(sum(resource_statues{5}{k}(group_start:group_end, :))) + rate;
    
            if group_rate1 > max_rate_per_group
                feas = false;
            end
    
            % 总速率是否超过限制
            if (resource_statues{2}{k} + rate) > max_total_rate
                feas = false;
            end
    
            % 检查该通道是否已被其他波束使用
            num_beams = 60;
            beam_idx = tasks(active(ii)).beam;
            for b = 1:num_beams
                if b ~= beam_idx && ismember(sol(active(ii), 3), resource_statues{6}{k}{b})
                    feas = false;
                    break;
                end
            end
    
            if b ~= beam_idx && ismember(sol(active(ii), 3), resource_statues{6}{k}{b})
                    feas = false;
            end
        end
    end
    
    % 2) 强制执行 p==0 任务，否则重罚
    unserved0 = sum(([tasks.Weight]==0) & (sol(:, 5)==1)');
    penalty0 = 1000 * unserved0;
    
    % 3) 计算带权带宽利用率
    weights = (5 - [tasks.Weight]) / 5;      % p=0→1.0, p=4→0.2
    for idx1 = 1:length(resource_statues{1})
        daikuanhe(idx1) = sum(resource_statues{1}{idx1});
    end
    util = mean(daikuanhe / 60e6);
    weightedUtil = - (util * mean(weights(sol(:, 5)==0)));
    
    obj = -weightedUtil + penalty0;
    if ~feas
        % 超限惩罚（同前）
        obj = obj + 1000;
    end
end