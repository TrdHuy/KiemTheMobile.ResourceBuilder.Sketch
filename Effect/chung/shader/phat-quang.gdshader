shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tượng Phật hiện ra trong Phật quang, đứng trên vòng khí, sóng âm màu khác lan rộng ra bốn phía. Gốc tọa độ là chân tượng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(40.0, 220.0, 1) = 140.0; // Chiều cao tượng
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.86; // Độ rõ của tượng
uniform float phat_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Phật quang
uniform float so_nan : hint_range(0.0, 30.0, 1) = 20.0; // Số nan sáng
uniform float tam_song : hint_range(60.0, 250.0, 1) = 220.0; // Tầm sóng âm
uniform float det_song : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ dẹt sóng âm
uniform float song_am : hint_range(0.0, 1.5, 0.01) = 1.0; // Sóng âm
uniform float khi_chan : hint_range(0.0, 1.5, 0.01) = 1.0; // Khí dưới chân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.80, 0.22); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.99, 0.80); // Màu sáng
group_uniforms;

uniform vec3 mau_song : source_color = vec3(0.16, 0.56, 0.84); // Màu sóng âm
// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}
void fragment(){
	vec2 p=diem(UV);float H=cao_vat,hien=muot(0.02,0.22,t),tat=1.0-muot(0.62,0.95,t);vec4 o=vec4(0.0);vec2 c=p+vec2(0.0,H*0.50);
	if(song_am>0.0){for(float i=0.0;i<2.0;i+=1.0){float k=clamp((t-0.16-0.16*i)/0.66,0.0,1.0),Rs=tam_song*mix(0.30,1.0,ra(k));vec2 q=c/vec2(1.0,det_song);float r=length(q),g=atan(q.y,q.x),n=texture(nhieu,vec2(g*0.4775*2.0,0.3+k*0.4)).r,x=(Rs-r)/(tam_song*0.17),e=smoothstep(0.0,0.06,x)*exp(-max(x,0.0)*1.9)*(0.45+0.65*n);vec4 v=quang(e*song_am,mau_song*0.40,mau_song,mix(mau_song,vec3(1.0),0.65),0.72);v=tren(net_sang(abs(r-Rs),1.0,mau_song*0.4,mau_song,mix(mau_song,vec3(1.0),0.7),0.9)*min(song_am,1.0),v);o=tren(v*sin(3.1416*pow(k,0.75))*(1.0-0.35*i),o);}}
	vec2 h=c+vec2(0.0,H*0.10);float rh=length(h),gh=atan(h.y,h.x),Rh=H*0.60*(0.6+0.4*ra(t/0.4));
	float hq=exp(-rh*rh/(Rh*Rh*0.75))*phat_quang;o=tren(quang(hq*0.85,toi,giua,sang,0.62)*hien*tat,o);
	if(so_nan>0.0){float a=abs(fract(gh/PI2*so_nan+t*0.6+0.5)-0.5)/so_nan*PI2*rh,e=exp(-a*a/(3.0+0.0014*Rh*Rh))*smoothstep(Rh*0.45,Rh*0.80,rh)*(1.0-smoothstep(Rh*0.95,Rh*1.40,rh));o=tren(quang(e*0.95*phat_quang,toi,giua,sang,0.70)*hien*tat,o);}
	o=tren(net_sang(min(abs(rh-Rh*0.82),abs(rh-Rh*0.74)+0.5),1.0,toi,giua,sang,0.95)*min(phat_quang,1.0)*hien*tat,o);
	vec2 d=p/vec2(1.0,0.42);float rd=length(d),gd=atan(d.y,d.x);
	if(khi_chan>0.0){float Rk=H*0.62*(0.5+0.5*ra(t/0.5)),n=texture(nhieu,d*0.011+vec2(0.0,t*0.25)).r*0.6+texture(nhieu,d*0.027+vec2(0.4,-t*0.2)).r*0.4,e=(1.0-smoothstep(Rk*0.45,Rk*1.05,rd+(n-0.5)*Rk*0.6))*smoothstep(0.30,0.62,n);float a=e*0.62*min(khi_chan,1.2)*hien*tat;o=tren(vec4(mix(mau_song*0.55,vec3(0.94,0.97,1.0),smoothstep(0.35,0.75,n))*a,a*0.88),o);}
	vec2 ts=vec2(textureSize(vat,0)),co_=vec2(H*ts.x/ts.y,H)*(0.82+0.18*ra(t/0.35));float nt=texture(nhieu,c*0.012+0.2).r,tan=muot(0.58,0.94,t)*1.1,con=mix(1.0,smoothstep(tan-0.14,tan,nt+0.02),step(0.001,tan));
	vec4 v=ve_vat(c,co_,0.45*exp(-pow((c.x/co_.x+c.y/co_.y-mix(-1.3,1.5,t))*3.0,2.0)))*do_ro*hien;float mep=(1.0-smoothstep(0.0,0.14,abs(nt+0.02-tan)))*step(0.001,tan)*v.a;v*=con;v.rgb+=mix(giua,sang,0.6)*mep*con*0.6;o=tren(v,o);
	float Rv=H*0.40,s=fract(-gd/PI2+t*1.2),dd=0.30+0.70*smoothstep(0.1,0.85,s)*(1.0-smoothstep(0.90,1.0,s));o=tren(net_sang(abs(rd-Rv),0.7+1.5*dd,toi,giua,sang,1.0)*dd*hien*tat,o);
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*7.3+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);b+=dom(p-vec2((fract(i*0.618)-0.5)*H*1.3,H*0.12-k*H*(0.8+0.6*z.y)),1.2+1.6*z2.y)*sin(k*3.1416);}b=min(b*bui_sang,1.0)*hien*tat;o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*b,b*0.65));}
	COLOR=cuoi(o)*COLOR.a;
}
