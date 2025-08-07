function seg = beam2seg(beam)
% ²¨Êø·Ö×é£¨60->12*5£©
if ismember(beam, [1, 27, 53, 34, 15])
    seg = 1;
elseif ismember(beam, [6, 36, 58, 26, 23])
    seg = 2;
elseif ismember(beam, [7, 44, 59, 18, 24])
    seg = 3;
elseif ismember(beam, [2, 28, 60, 25, 16])
    seg = 4;
elseif ismember(beam, [12, 29, 48, 11, 31])
    seg = 5;
elseif ismember(beam, [19, 37, 54, 5, 39])
    seg = 6;
elseif ismember(beam, [20, 45, 55, 10, 47])
    seg = 7;
elseif ismember(beam, [13, 38, 49, 17, 40])
    seg = 8;
elseif ismember(beam, [14, 51, 56, 4, 32])
    seg = 9;
elseif ismember(beam, [21, 57, 50, 3, 41])
    seg = 10;
elseif ismember(beam, [30, 52, 43, 8, 42])
    seg = 11;
elseif ismember(beam, [22, 46, 35, 9, 33])
    seg = 12;
elseif ismember(beam, [61])
    seg = 13;
end
end