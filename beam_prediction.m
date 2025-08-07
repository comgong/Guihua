function p_beam = beam_prediction(position_of_calculation, interval_time)
% 输入前面一串地理位置
observation_num= length(position_of_calculation);   % 观测次数


measurements_of_x=position_of_calculation(:,1)';  %测量值/观测值 矩阵
measurements_of_y=position_of_calculation(:,2)';  %测量值/观测值 矩阵
measurements_of_z=position_of_calculation(:,3)';  %测量值/观测值 矩阵

% 初始化
pf_of_x_1=0.05*ones(3,3); % 需要迭代的估计均方误差
pf_of_y_1=0.05*ones(3,3); % 需要迭代的估计均方误差
pf_of_z_1=0.05*ones(3,3); % 需要迭代的估计均方误差

pf_of_x_1=[1.63955098208138e-08,2.51410308482950e-10,1.92646874636291e-12;2.54730117417821e-10,5.88081457736411e-12,5.98040803632055e-14;1.96714307834535e-12,6.01135782034258e-14,9.16100665296366e-16];
pf_of_y_1=[1.63955098208138e-08,2.51410308482950e-10,1.92646874636291e-12;2.54730117417821e-10,5.88081457736411e-12,5.98040803632055e-14;1.96714307834535e-12,6.01135782034258e-14,9.16100665296366e-16];
pf_of_z_1=[1.09546909709767e-08,1.11633595576668e-10,5.73015980519696e-13;1.12610479828593e-10,1.74029801623348e-12,1.19524689800282e-14;5.81096163697910e-13,1.19939841706384e-14,1.23217195219125e-16];

xf_of_x_1=[measurements_of_x(1) ; 0;0];
xf_of_y_1=[measurements_of_y(1) ; 0;0];
xf_of_z_1=[measurements_of_z(1) ; 0;0];

H_1=[1 0 0];
Q=0.001;
R=0.5^2;

Q_of_x_1=Q;         %通过调整Q可以改变估计误差,决定了跟踪的快慢，收敛的快慢,也决定了误差的大小
R_of_x_1=R;

Q_of_y_1=Q;        
R_of_y_1=R;

Q_of_z_1=Q;         
R_of_z_1=R;

value_of_x_1(1)=measurements_of_x(1);
value_p_of_x_1(1)=measurements_of_x(1);
value_of_y_1(1)=measurements_of_y(1);
value_p_of_y_1(1)=measurements_of_y(1);
value_of_z_1(1)=measurements_of_z(1);
value_p_of_z_1(1)=measurements_of_z(1);

% 观测点时间差
interval_time=10;

% 开始滤波
for k=2:observation_num
    d_T=interval_time; %两个观测时刻的时间差
    Phi=[1 d_T 1/2*d_T^2; 0 1 d_T;0 0 1];  %状态转移矩阵
    LL=[1/6*d_T^3; 1/2*d_T^2 ;d_T];  %系统扰动矩阵
    z_of_x_1=measurements_of_x(k); %新时刻的测量值/观测值 
    z_of_y_1=measurements_of_y(k); %新时刻的测量值/观测值 
    z_of_z_1=measurements_of_z(k); %新时刻的测量值/观测值 
    
    % 滤波
    [ xf_of_x_1,xp_of_x,pf_of_x_1 ] = KF_function( H_1,Phi,LL,Q_of_x_1,R_of_x_1,xf_of_x_1,pf_of_x_1,z_of_x_1 );
    [ xf_of_y_1,xp_of_y,pf_of_y_1 ] = KF_function( H_1,Phi,LL,Q_of_y_1,R_of_y_1,xf_of_y_1,pf_of_y_1,z_of_y_1 );
    [ xf_of_z_1,xp_of_z,pf_of_z_1 ] = KF_function( H_1,Phi,LL,Q_of_z_1,R_of_z_1,xf_of_z_1,pf_of_z_1,z_of_z_1 );
    
    value_of_x_1(k)=xf_of_x_1(1); % 滤波值
    value_of_vx(k)=xf_of_x_1(2); % 滤波值
    value_p_of_x(k)=xp_of_x(1); % 预估值

    value_of_y_1(k)=xf_of_y_1(1); % 滤波值
    value_of_vy(k)=xf_of_y_1(2); % 滤波值   
    value_p_of_y(k)=xp_of_y(1); % 预估值
    
    value_of_z_1(k)=xf_of_z_1(1); % 滤波值
    value_of_vz(k)=xf_of_z_1(2); % 滤波值
    value_p_of_z(k)=xp_of_z(1); % 预估值
end
for i=1:observation_num 
    [longitude(i) latitude(i) high(i)]=cosych1013(position_of_calculation(i,1),position_of_calculation(i,2),position_of_calculation(i,3)); 
%     [longitude_u(i) latitude_u(i) high_u(i)]=cosych1013(real_position(i,1),real_position(i,2),real_position(i,3));
    [longitude_f(i) latitude_f(i) high_f(i)]=cosych1013(value_p_of_x(i),value_p_of_y(i),value_p_of_z(i));
%     distance_error_of_calculation(i)=norm(position_of_calculation(i,:)- real_position(i,:) );
%     distance_error_of_filter(i)=norm(real_position(i,:)- [ value_of_x_1(i),value_of_y_1(i),value_of_z_1(i) ] );   
end

% 波束预测
pos=[latitude_f(end) longitude_f(end)];  %目标所在位置的纬度  经度
p_beam = 62 - judge_beam(pos);  % 所在波束的编号
end