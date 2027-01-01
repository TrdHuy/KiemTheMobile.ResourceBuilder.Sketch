shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng ren vàng trên đất bện dây lửa đỏ, thớ sáng mảnh dựng thành ống quanh người, tơ khói vàng vờn bên trong, đốm sao bay lên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 62.0; // Vòng đất rộng
uniform float cao_cot : hint_range(40.0, 170.0, 1) = 122.0; // Ống thớ cao
uniform float vong_ren : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng ren
uniform float day_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Dây lửa
uniform float tho_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Thớ sáng
uniform float to_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ khói

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.30, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.86, 0.70, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.48); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(0.80, 0.22, 0.02); // Màu lửa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,60.0),d=c/vec2(1.0,0.54);float r=length(d),g=atan(d.y,d.x),R=ban_kinh*mix(0.80,1.0,ra(t/0.6)),hien=smoothstep(0.0,0.30,t),tat=1.0-smoothstep(0.80,1.0,t),dc=1.0-smoothstep(0.70,0.90,t);vec4 o=vec4(0.0);
	// ren: hai lớp nan chéo cắt nhau trong vành
	float x=(r-R*0.66)/(R*0.36),tv=smoothstep(-0.05,0.05,x)*(1.0-smoothstep(0.95,1.05,x)),a1=abs(sin(g*18.0+x*3.1+t*2.0)),a2=abs(sin(g*18.0-x*3.1-t*2.0)),ren=max(1.0-smoothstep(0.10,0.42,a1),1.0-smoothstep(0.10,0.42,a2)),vv=exp(-pow((r-R*0.66)/1.5,2.0))+exp(-pow((r-R)/1.3,2.0));
	o=vec4(mix(toi,giua,0.6),0.66)*tv*0.46*hien*tat*vong_ren;o=tren(vec4(mix(giua,sang,ren*0.4),0.88)*min(tv*ren*0.86+vv*0.80,1.0)*hien*tat*vong_ren,o);
	// dây lửa bện quanh vành
	float b=0.0;for(float i=0.0;i<3.0;i+=1.0)b+=exp(-pow((r-R*1.13-R*0.055*sin(g*13.0+i*2.09+t*6.0))/1.5,2.0));o=cong(o,vec4(mix(mau_lua,giua,0.25+0.35*sin(g*26.0)),0.86)*min(b,1.0)*0.58*hien*dc*day_lua);
	float xx=clamp(c.x/(R*1.14),-1.0,1.0),s=sqrt(1.0-xx*xx),fl=0.0;for(float i=-1.0;i<2.0;i+=2.0){float yv=s*i*R*1.14*0.54,h=(yv-c.y)/(R*0.72),nl=may(vec2(c.x/6.0+i*9.0,(c.y+t*90.0)/12.0));fl+=smoothstep(-0.04,0.06,h)*(1.0-smoothstep(0.02,0.10+1.3*max(nl-0.42,0.0)*(0.4+1.3*abs(xx)),h))*step(abs(c.x),R*1.14);}o=cong(o,vec4(mau_lua,0.72)*min(fl,1.0)*0.80*hien*dc*day_lua);
	// ống thớ dựng: thớ mảnh theo góc quanh ống, mặt sau mờ hơn
	float Rc=R*0.68,X=c.x/Rc,f=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float gg=(i+z.x)/30.0*PI2+t*0.6,yy=sin(gg)*Rc*0.54,H=cao_cot*(0.62+0.45*z.y)*mix(0.55,1.0,ra(t/0.5)),h=(yy-c.y)/H;f+=exp(-pow((c.x-cos(gg)*Rc)/(0.45+0.9*z.x*z.x),2.0))*smoothstep(0.0,0.04,h)*(1.0-smoothstep(0.55,1.0,h))*(sin(gg)>0.0?0.75:0.42);}
	float ong=smoothstep(1.02,0.96,abs(X))*smoothstep(0.0,0.06,(sqrt(max(1.0-X*X,0.0))*Rc*0.54-c.y)/cao_cot)*(1.0-smoothstep(0.1,0.95,-c.y/cao_cot));o=cong(o,vec4(mix(toi,giua,0.4),0.5)*ong*0.34*smoothstep(0.10,0.40,t)*dc*tho_sang);o=cong(o,vec4(mix(giua,sang,0.25*min(f,1.0)),0.82)*min(f,1.0)*0.86*smoothstep(0.06,0.42,t)*dc*tho_sang);
	// tơ khói: gân nhiễu
	float n=may(vec2(p.x/15.0,(p.y+t*46.0)/22.0)),ga=smoothstep(0.46,0.72,n),vt=(1.0-smoothstep(0.55,1.0,length((p-vec2(0.0,6.0))/vec2(0.72,1.15))/ban_kinh));o=cong(o,vec4(mix(toi,giua,0.55),0.60)*ga*vt*0.55*smoothstep(0.05,0.22,t)*(1.0-smoothstep(0.82,0.98,t))*to_khoi);
	float ss=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+4.0);vec2 e=p-vec2((z.x-0.5)*190.0,30.0-110.0*(z.y*0.7+t*0.5));ss+=sao4(xoay(0.785)*e,1.3,2.0)*(0.3+0.7*abs(sin(t*6.0+i*2.0)));}o=cong(o,vec4(sang,0.92)*min(ss,1.0)*hien*tat);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
