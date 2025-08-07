%% 根据卫星位置与天线轴向往北偏移角度计算天线轴向矢量
%% （往北偏移一般只针对GEO卫星讨论，非GEO卫星默认天线轴向指向地心）
function [vector]=antenna_axie(sat,angle)
% sat 卫星位置
% angle 天线轴向往北偏移角度

% 卫星三维坐标
x=sat(1);
y=sat(2);
z=sat(3);
L1=sqrt(x*x+y*y);

A=atan(z/L1)/pi*180;
B=90-A;
D=180-angle-B;

L1=norm(sat);
L2=L1/sind(D)*sind(angle);
vector1=[0 0 L2];
vector=vector1-[x y z];

vector=vector/norm(vector);
end