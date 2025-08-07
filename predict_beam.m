function [beam_pre, speed_pre, flag] =  predict_beam(lon, lat, high, time, speed, stastic_num)

k = stastic_num;
lon_sta = [];
lat_sta = [];
high_sta = [];
speed_sta = [];
time_sta = [];
for i=1:k
    lon_sta = [lon(end-i+1), lon_sta];
    lat_sta = [lat(end-i+1), lat_sta];
    high_sta = [high(end-i+1), high_sta];
    speed_sta = [speed(end-i+1), speed_sta];
    time_sta = [time(end-i+1), time_sta];
    

    





end