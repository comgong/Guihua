function [ beam ] = judge_beam( pos )
%% 判断输入的位置在第几个波束的覆盖范围内
% 输入 xt=【纬度 经度】
% 输出 beam 所在波束的编号
%读取波束中心位置
load 61.mat  

xt=lla2ecef([pos(1) pos(2) 0])/1000;


for sensor_num=1:61
    target_pointing_pos_lla=sensor_center_lla(sensor_num,:);  %波束目标位置，纬经高
    target_pointing_pos=lla2ecef(target_pointing_pos_lla)/1000; %波束目标位置，地固坐标系下的xyz坐标
    
    % 此时波束中心位置的可见性
    target_pointing_pos_visiblity=analysis_visiblity(sat_pos,antenna,8.7,target_pointing_pos);
    % 判断该散点是否在卫星可见视场内
    temp_visiblity_minor_lobe=analysis_visiblity(sat_pos,antenna,8.7,xt);
    
    temp_vector1=target_pointing_pos-sat_pos;  %由卫星指向散点的矢量
    temp_vector2=xt-sat_pos;                   %由卫星指向波束目标位置的矢量
    angle_temp=acos(temp_vector1*temp_vector2'/norm(temp_vector1)/norm(temp_vector2))/pi*180;  % 上述两指向矢量夹角
    
    % 波束中心指向目标位置，主瓣宽度较小的一个波束
    if abs(angle_temp)<=1.1   % 当两指向矢量夹角小于主瓣宽度
        temp_visiblity=1; %该点在波束覆盖范围内
    else
        temp_visiblity=0;
    end
    % 可见性集合
    visiblity(sensor_num)=temp_visiblity & temp_visiblity_minor_lobe & target_pointing_pos_visiblity;
end

beam=find(visiblity==1);
end
