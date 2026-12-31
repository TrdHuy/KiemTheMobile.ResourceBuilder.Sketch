shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật thể đứng tại chỗ (tượng, chuông, sen, gai, đầu lâu) có hào quang, nan sáng, vòng đất. Tắt "Hiện rồi tắt" để lặp.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(16.0, 220.0, 1) = 96.0; // Chiều cao vật
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.95; // Độ rõ của vật
uniform float moc_len : hint_range(0.0, 1.0, 1) = 0.0; // Mọc lên từ dưới
uniform float bay_len : hint_range(0.0, 100.0, 1) = 0.0; // Bay lên
uniform float dap_denh : hint_range(0.0, 8.0, 0.1) = 0.0; // Dập dềnh
uniform float lat : hint_range(0.0, 1.0, 1) = 0.0; // Lật trái phải
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float so_nan : hint_range(0.0, 24.0, 1) = 0.0; // Số nan sáng
uniform float vong_sau : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòng sau lưng
uniform float vong_dat : hint_range(0.0, 2.0, 0.01) = 0.0; // Vòng sáng trên đất
uniform float tia_dung : hint_range(0.0, 2.0, 0.01) = 0.0; // Tia đứng
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.26, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.14,0.72),vao_ra),lon=mix(1.0,0.62+0.38*ra(t/0.26),vao_ra),tan=mix(0.0,muot(0.58,1.0,t),vao_ra);vec4 o=vec4(0.0);
	vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_vat*ts.x/ts.y,cao_vat)*lon;float nhun=sin(t*PI2)*dap_denh,len=bay_len*mix(0.5,ra(t),vao_ra),chan=cao_vat*0.5;
	vec2 c=vec2(0.0,-len+nhun),q=p-c;float day_=chan+2.0;
	// hào quang sau lưng: đĩa mềm và nan sáng quay chậm
	float r=length(q/vec2(1.0,1.05)),R=cao_vat*0.62,g=atan(q.y,q.x),hq=exp(-r*r/(R*R*0.55))*hao_quang*(0.80+0.12*sin(t*PI2));o=tren(quang(hq*0.72,toi,giua,sang,0.52),o);
	if(so_nan>0.0){float a=abs(fract(g/PI2*so_nan+t+0.5)-0.5)/so_nan*PI2*r,e=exp(-a*a/(4.0+0.0010*R*R))*smoothstep(R*0.35,R*0.75,r)*(1.0-smoothstep(R*0.95,R*1.45,r));o=tren(quang(e*0.95,toi,giua,sang,0.70),o);}
	if(vong_sau>0.0)o=tren(net_sang(abs(r-R*0.98),1.3,toi,giua,sang,1.0)*min(vong_sau,1.0),o);
	// vòng sáng trên đất
	if(vong_dat>0.0){vec2 d=(p-vec2(0.0,day_))/vec2(1.0,0.42);float rd=length(d),Rd=cao_vat*0.55*mix(1.0,0.4+0.75*ra(t/0.6),vao_ra),n=texture(nhieu,vec2(atan(d.y,d.x)*0.4775+t,rd*0.012)).r,b=(rd-Rd)/(Rd*0.16);
		o=tren(quang(exp(-b*b)*(0.5+0.6*n)*vong_dat+0.35*vong_dat*(1.0-smoothstep(0.0,Rd,rd)),toi,giua,sang,0.62),o);o=tren(net_sang(abs(rd-Rd),1.1,toi,giua,sang,0.95)*min(vong_dat,1.0),o);}
	if(tia_dung>0.0){float e=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.7+1.0+hat_giong);float x=(z.x-0.5)*cao_vat*1.1,h=fract(z.y+t);vec2 u=p-vec2(x,day_-h*cao_vat*1.2);e+=exp(-u.x*u.x*0.9)*exp(-abs(u.y)/(cao_vat*0.16))*sin(h*3.1416);}o=tren(quang(min(e,1.1)*tia_dung,toi,giua,sang,0.72),o);}
	// vật: hiện từ dưới lên, tan theo nhiễu
	vec4 v=ve_vat(vec2(lat>0.5?-q.x:q.x,q.y),co_,0.40*exp(-pow((q.x/co_.x+q.y/co_.y-mix(-1.4,1.4,t))*3.2,2.0)));
	float nt=texture(nhieu,q*0.011+0.2).r,con=mix(1.0,smoothstep(tan*1.1-0.12,tan*1.1,nt+0.02),step(0.001,tan)),hien=mix(1.0,smoothstep(-0.12,0.05,q.y/co_.y+0.5-(1.0-muot(0.0,0.24,t))),vao_ra*moc_len);
	float mep=(1.0-smoothstep(0.0,0.16,abs(nt+0.02-tan*1.1)))*step(0.001,tan)*v.a;
	v*=con*hien*do_ro;v.rgb+=mix(giua,sang,0.6)*mep*con*0.6;o=tren(v,o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*7.3+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);s+=dom(p-vec2((fract(i*0.618)-0.5)*cao_vat*1.25,day_-k*cao_vat*(0.7+0.7*z.y)),1.1+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.65));}
	COLOR=cuoi(o*env)*COLOR.a;
}
