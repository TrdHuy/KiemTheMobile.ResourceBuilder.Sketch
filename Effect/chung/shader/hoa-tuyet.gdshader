shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa tuyết sáu cánh tỏa ra, rơi xuống hoặc bay lên trong màn sương lạnh; có thể thêm gai băng, chớp, cột sáng và vòng băng trên đất. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 150.0, 1) = 70.0; // Bán kính
uniform float det : hint_range(0.3, 1.4, 0.01) = 1.0; // Tỉ lệ cao trên rộng
uniform float so_hoa : hint_range(0.0, 20.0, 1) = 12.0; // Số hoa tuyết
uniform float co_hoa : hint_range(3.0, 30.0, 0.5) = 9.0; // Cỡ hoa tuyết
uniform float toe : hint_range(0.0, 1.0, 1) = 1.0; // Tỏa ra từ tâm
uniform float roi : hint_range(-160.0, 160.0, 1) = 20.0; // Quãng rơi, âm là bay lên
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương lạnh
uniform float xo_tia : hint_range(0.0, 1.0, 0.01) = 0.5; // Sương xơ thành tia
uniform float gai_bang : hint_range(0.0, 2.0, 0.01) = 0.0; // Gai băng
uniform float so_gai : hint_range(6.0, 30.0, 1) = 16.0; // Số gai
uniform float chop : hint_range(0.0, 2.0, 0.01) = 0.8; // Chớp giữa
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột sáng
uniform float vong_dat : hint_range(0.0, 2.0, 0.01) = 0.0; // Vòng băng trên đất
uniform float ha_vong : hint_range(0.0, 100.0, 1) = 40.0; // Vòng băng thấp hơn tâm
uniform float hat_tuyet : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt tuyết
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.11, 0.30, 0.75); // Màu đậm
uniform vec3 giua : source_color = vec3(0.35, 0.77, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.98, 1.00); // Màu sáng
uniform vec3 mau_cot : source_color = vec3(0.71, 0.55, 0.94); // Màu cột sáng
group_uniforms;

// bông tuyết sáu nhánh, e tính theo bán kính bông; trả khoảng cách tới nét
float bong_tuyet(vec2 e){
	float g=PI2/6.0,a=atan(e.y,e.x);a=abs(mod(a+g*0.5,g)-g*0.5);vec2 q=length(e)*vec2(cos(a),sin(a));
	float d=doan(q,vec2(0.0),vec2(1.0,0.0));d=min(d,doan(q,vec2(0.48,0.0),vec2(0.74,0.26)));return min(d,doan(q,vec2(0.74,0.0),vec2(0.92,0.18)));
}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,det);float env=mix(1.0,bien(0.08,0.56),vao_ra),no=mix(1.0,ra(t/0.45),vao_ra),tan=mix(0.0,muot(0.35,1.0,t),vao_ra),R=ban_kinh,r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,q*0.0060+vong(0.05)).r*0.6+texture(nhieu,q*0.0150-vong(0.05)+0.3).r*0.4,Rn=R*mix(0.40,0.98,no);
	if(suong>0.0){float soi=texture(nhieu,vec2(g*0.9549,r*0.004-no*0.25)).r,m=(1.0-smoothstep(Rn*0.30,Rn,r+(n-0.5)*R*0.40+(soi-0.5)*R*0.70*xo_tia))*(0.42+0.70*n)*mix(1.0,smoothstep(tan*0.75-0.28,tan*0.75+0.18,n+0.25*r/R),step(0.001,tan));o=quang(m*suong,toi,giua,sang,0.58);}
	if(vong_dat>0.0){vec2 e=(p-vec2(0.0,ha_vong))/vec2(1.0,0.46);float re=length(e),ge=atan(e.y,e.x),Rv=R*0.72*mix(0.5,1.0,no),nv=texture(nhieu,vec2(ge*0.4775+t,re*0.01)).r;o=tren(quang((1.0-smoothstep(Rv*0.7,Rv*1.25,re))*(0.30+0.4*nv)*vong_dat,toi,giua,sang,0.52),o);for(float i=0.0;i<3.0;i+=1.0){vec4 v=net_sang(abs(re-Rv*(1.05-0.22*i)-3.0*sin(ge*2.0+t*PI2+i*2.0))*0.7,0.8+1.1*nv,toi,giua,sang,1.0)*min(vong_dat,1.0)*(1.0-0.2*i);if(e.y<0.0)o=tren(v*0.65,o);else truoc=tren(v,truoc);}}
	if(cot_sang>0.0){float w=R*0.48,x=p.x/w,h=(ha_vong+sqrt(max(0.0,1.0-x*x))*w*0.3-p.y)/(R*1.9*mix(1.0,ra(t/0.35),vao_ra)),v=texture(nhieu,vec2(p.x*0.020,0.3+t)).r;float e=(1.0-smoothstep(0.55,1.05,abs(x)))*smoothstep(-0.02,0.05,h)*pow(max(1.0-h,0.0),1.1)*(0.45+0.9*smoothstep(0.35,0.7,v));o=tren(quang(e*cot_sang,mau_cot*0.45,mau_cot,mix(mau_cot,vec3(1.0),0.6),0.62),o);}
	if(gai_bang>0.0){float d=0.0;for(float k=-1.0;k<2.0;k+=1.0){float j=mod(floor((g/PI2+0.5)*so_gai)+k+so_gai,so_gai);vec2 z=bam(j*4.7+hat_giong+1.0);float gg=((j+0.25+0.5*z.x)/so_gai-0.5)*PI2;vec2 v=vec2(cos(gg),sin(gg));float x=dot(q,v),y=dot(q,vec2(-v.y,v.x)),L0=R*(0.55+0.42*z.y)*no,x0=R*0.10+(L0-R*0.1)*0.75*tan,h=clamp((x-x0)/max(L0-x0,1.0),0.0,1.0),w=R*0.034*(h<0.35?h/0.35:(1.0-h)/0.65)*step(x0,x)*step(x,L0),dn=abs(y)-w,a=(1.0-smoothstep(-0.7,0.7,dn))*step(0.05,w);
			vec4 v4=vec4(mix(mix(giua,sang,0.30),vec3(1.0),y>0.0?0.80:0.18)*a,a*0.90);o=tren(v4*min(gai_bang,1.0)*(1.0-0.8*tan),o);}}
	for(float i=0.0;i<20.0;i+=1.0){if(i>=so_hoa)break;vec2 z=bam(i*3.9+hat_giong+1.0),z2=bam(i*5.3+4.0);float k=mix(fract(t+z2.x),clamp((t-0.05-0.18*z2.x)/0.77,0.0,1.0),vao_ra),gg=i*2.39996+z.x,xa=R*(0.25+0.70*z.y)*mix(1.0,ra(k*1.3),toe);vec2 c=vec2(cos(gg),sin(gg)*det)*xa+vec2(sin(k*4.0+i)*4.0,roi*(k-mix(0.5,0.0,toe)));float co_=co_hoa*(0.55+0.75*z2.y),hien=muot(0.0,0.18,k)*(1.0-muot(0.68,1.0,k));vec2 e=xoay((z.x-0.5)*3.0*k+z.y*6.0)*(p-c)/co_;if(dot(e,e)>4.0)continue;
		float d=bong_tuyet(e)*co_;o=tren(net_sang(d,0.55,toi,mix(giua,sang,0.4),vec3(1.0),1.0)*hien,o);float l=exp(-dot(e,e)*3.0)*0.35*hien;o=cong(o,vec4(sang*l,l*0.5));}
	o=tren(truoc,o);
	float ch=min(exp(-r*r/(R*R*0.055))*1.2,1.0)*chop*mix(0.6+0.1*sin(PI2*t),1.0-muot(0.22,0.62,t),vao_ra);ch=min(ch,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*ch,ch*0.82),o);
	if(hat_tuyet>0.0){float s=0.0;for(float i=0.0;i<36.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+7.0),z2=bam(i*4.7+2.0);float k=mix(fract(t+z2.x),clamp((t-0.25*z2.x)/0.72,0.0,1.0),vao_ra),gg=z.x*PI2;s+=dom(p-vec2(cos(gg),sin(gg)*det)*R*(0.20+0.85*z.y)*mix(1.0,ra(k),toe)-vec2(0.0,roi*(k-mix(0.5,0.0,toe))),1.0+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*hat_tuyet,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
