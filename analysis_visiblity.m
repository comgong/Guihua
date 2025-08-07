%% 根据卫星位置、天线轴向、天线半波束角度、目标位置计算目标对卫星的可见性
function [return_result]=analysis_visiblity(sat,vector,angle,target)
% sat 卫星位置矢量
% vector 天线轴线矢量，从卫星指向地球
% angle 天线半波束角度,单位，度
% target 目标位置矢量
% return_result 返回结果 可见返回1 不可见返回0

sat=reshape(sat,1,[]);
target=reshape(target,1,[]);
vector=reshape(vector,1,[]);
V1=target-sat;

angle_temp=acos(vector*V1'/norm(vector)/norm(V1))/pi*180;

angle_limit=asin(6378.137/norm(sat))/pi*180; %临界角度
% 首先判断角度
if angle_temp<angle_limit
    if angle_temp <= angle
        temp_return_1=1;
    else
        temp_return_1=0;
    end
else
    temp_return_1=0;
end
% 然后判断距离
LL=norm(V1);

LLL=norm(sat)*sind(180-90-angle_limit);
if LL <LLL
	temp_return_2=1;
else 
    temp_return_2=0;
end



% 只有同时满足角度要求与距离要求才算是可见
return_result=0;
if temp_return_1 == 1
    if temp_return_2 ==1
        return_result=1;
    end
end

end


