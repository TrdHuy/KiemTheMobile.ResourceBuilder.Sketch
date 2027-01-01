shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng kinh văn: các hàng chữ chạy quanh vòng nằm trên đất hoặc dựng thành trụ, có sao lấp lánh trên viền. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 58.0; // Bán kính
uniform float nghieng : hint_range(0.25, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float so_chu : hint_range(8.0, 40.0, 1) = 22.0; // Số chữ một vòng
uniform float nen_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Nền sáng
uniform float vong_nam : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng chữ trên đất
uniform float so_tru : hint_range(0.0, 4.0, 1) = 0.0; // Số hàng chữ dựng
uniform float cao_tru : hint_range(20.0, 180.0, 1) = 90.0; // Chiều cao trụ
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột sáng
uniform float so_sao : hint_range(0.0, 12.0, 1) = 9.0; // Số sao trên viền
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.6; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.23, 0.10, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.61, 0.36, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.88, 1.00); // Màu sáng
uniform vec3 mau_cot : source_color = vec3(0.88, 0.38, 0.88); // Màu cột sáng
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
// chữ kinh giả: mỗi chữ là vài nét nối ngẫu nhiên trên lưới 3 x 3, e trong khoảng -0,5..0,5
float chu(vec2 e,float ma){
	float d=9.0;for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(ma*7.3+i*2.9),z2=bam(ma*5.1+i*4.7+1.0);vec2 a=(floor(z*2.99)-1.0)*0.33,b=(floor(z2*2.99)-1.0)*0.33;if(i<1.0){a=vec2(-0.36,-0.36);b=vec2(0.36,-0.36);}d=min(d,doan(e,a,b));}
	return d;
}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.10,0.68),vao_ra),no=mix(1.0,0.45+0.55*ra(t/0.35),vao_ra),R=ban_kinh*no,r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,vec2(g*0.4775+t,r*0.008)).r;o=quang((1.0-smoothstep(R*0.90,R*1.22,r))*(0.42+0.30*n+0.25*smoothstep(R*0.3,R,r))*nen_sang,toi,giua,sang,0.52);
	if(vong_nam>0.0){float rong=R*0.21,rm=R*0.86;for(float i=0.0;i<3.0;i+=1.0){float Ri=i<1.0?rm-rong*0.62:(i<2.0?rm+rong*0.62:R*1.12);o=tren(net_sang(abs(r-Ri),i>1.0?0.5:0.9,toi,giua,sang,0.95)*min(vong_nam,1.0)*(i>1.0?0.6:1.0),o);}
		float a=fract(g/PI2+t/so_chu)*so_chu,ma=mod(floor(a)-floor(t+0.0001),so_chu);vec2 e=vec2(fract(a)-0.5,(r-rm)/rong);float bc=PI2*rm/so_chu;e.x*=bc/rong;e.y=e.y;if(abs(e.x)<0.60&&abs(e.y)<0.55)o=tren(net_sang(chu(e,mod(ma,7.0)+1.0+hat_giong)*rong/0.95,0.75,toi,mix(giua,sang,0.6),vec3(1.0),1.0)*min(vong_nam,1.0),o);
		float ch=smoothstep(0.30,0.45,abs(fract(g/PI2*so_chu*3.0)-0.5))*exp(-pow((r-R*1.06)/1.5,2.0));o=cong(o,vec4(sang*ch*0.7,ch*0.5)*min(vong_nam,1.0));}
	if(cot_sang>0.0){float x=p.x/(R*0.56),h=(sqrt(max(0.0,1.0-x*x))*R*0.56*nghieng-p.y)/(cao_tru*1.35),v=texture(nhieu,vec2(p.x*0.022,0.3+t)).r,e=(1.0-smoothstep(0.86,1.02,abs(x)))*smoothstep(-0.01,0.03,h)*pow(max(1.0-h,0.0),0.9)*(0.45+0.9*smoothstep(0.35,0.7,v))*mix(1.0,muot(0.06,0.25,t),vao_ra);
		o=tren(quang(e*cot_sang,mau_cot*0.5,mau_cot,mix(mau_cot,vec3(1.0),0.65),0.72),o);}
	for(float i=0.0;i<4.0;i+=1.0){if(i>=so_tru)break;float y0=-cao_tru*(i+0.35)/so_tru*mix(1.0,ra(t/0.4),vao_ra),Rt=R*(1.0-0.10*mod(i,2.0)),x=clamp(p.x/Rt,-1.0,1.0),s=sqrt(1.0-x*x),cao=ban_kinh*0.20;if(abs(p.x)>Rt+3.0)continue;
		for(float j=0.0;j<2.0;j+=1.0){float sau=j<0.5?-1.0:1.0,y=p.y-y0-sau*s*Rt*nghieng*0.55,gc=atan(sau*s,x),so=floor(so_chu*0.8+0.5),a=fract(gc/PI2+(mod(i,2.0)<0.5?t:-t)*2.0/so+i*0.13)*so,co=min(1.0,s*3.0);vec2 e=vec2((fract(a)-0.5)*(PI2*Rt/so)/cao,y/cao);
			if(abs(e.y)<0.7&&abs(e.x)<0.62){float ma=mod(floor(a)-(mod(i,2.0)<0.5?1.0:-1.0)*floor(t*2.0+0.0001)+so*2.0,so);vec4 v=net_sang(chu(e,mod(ma,5.0)*1.0+2.0+i)*cao/0.95,0.8,toi,mix(giua,sang,0.6),vec3(1.0),1.0)*co*(sau<0.0?0.45:1.0);if(sau<0.0)o=tren(v,o);else truoc=tren(v,truoc);}
			float d=min(abs(y-cao*0.72),abs(y+cao*0.72));vec4 w=net_sang(d*max(s,0.35),0.35,toi,giua,sang,0.6)*(sau<0.0?0.5:1.0);if(sau<0.0)o=tren(w,o);else truoc=tren(w,truoc);}}
	o=tren(truoc,o);
	if(so_sao>0.0){float s=0.0;for(float i=0.0;i<12.0;i+=1.0){if(i>=so_sao)break;float gg=(i+t)/so_sao*PI2,nh=0.70+0.30*sin(PI2*(t+i/so_sao*3.0));vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*0.70-vec2(0.0,R*0.10);s+=sao4(p-c,1.7)*nh;}
		s=min(s,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.7)*s,s*0.85));}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.3+0.8*z.y)+vec2(0.0,k*mix(30.0,cao_tru,step(0.5,so_tru))),1.1+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
