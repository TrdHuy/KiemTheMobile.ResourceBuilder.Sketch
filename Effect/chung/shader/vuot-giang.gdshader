shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay, móng vuốt giáng từ trên xuống (hoặc trồi từ dưới đất lên) rồi nổ tung mặt đất. "Còn lại" giữ mờ ở khung cuối.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_vat : hint_range(20.0, 160.0, 1) = 70.0; // Chiều dài vật
uniform float goc_vat : hint_range(-180.0, 180.0, 1) = -90.0; // Góc xoay vật
uniform float cao_roi : hint_range(0.0, 180.0, 1) = 110.0; // Độ cao rơi
uniform float troi_len : hint_range(0.0, 1.0, 1) = 0.0; // Trồi từ dưới lên
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 84.0; // Bán kính mặt đất
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float vet_nut : hint_range(0.0, 1.5, 0.01) = 1.0; // Vết nứt
uniform float khi_doc : hint_range(0.0, 1.5, 0.01) = 0.9; // Khí độc
uniform float hat_doc : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt độc bắn lên
uniform float vet_roi : hint_range(0.0, 1.5, 0.01) = 0.8; // Vệt sáng lúc rơi
uniform float con_lai : hint_range(0.0, 1.0, 0.01) = 0.0; // Còn lại ở khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.40+loe,0.0,1.0));c=mix(c,sang,ria*0.5);return vec4(c*a,a*0.95);
}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),R=ban_kinh,k=clamp((t-0.24)/0.76,0.0,1.0),no=ra(k/0.6),cuoi_=mix(1.0,con_lai,muot(0.50,0.98,t));vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.0098+vec2(hat_giong,k*0.10)).r*0.6+texture(nhieu,d*0.025-vec2(k*0.12,0.3)).r*0.4,Rk=R*(0.35+0.62*no),co=muot(0.20,0.30,t);
	o=mem((1.0-smoothstep(Rk*0.35,Rk,r+(n-0.5)*Rk*0.40))*(0.35+0.95*n)*khi_doc*co,toi,mix(toi,giua,0.75),giua,0.74);
	float b=(r-Rk*0.93)/(R*0.055);o=tren(mem(exp(-b*b)*(0.35+0.7*n)*co,toi,giua,sang,0.70),o);
	if(vet_nut>0.0){float m=0.0,mq=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*4.9+hat_giong+3.0);float g=(i+0.7*z.x)/13.0*PI2;vec2 u=vec2(cos(g),sin(g));float l=dot(d,u),den=R*(0.45+0.45*z.y)*no,ng=dot(d,vec2(-u.y,u.x))+gap(l/9.0+i,i*3.0)*6.0*smoothstep(0.0,12.0,l),h=clamp(l/max(den,1.0),0.0,1.0),w=1.7*(1.0-h)+0.2;m=max(m,(1.0-smoothstep(w-0.5,w+0.7,abs(ng)))*step(2.0,l)*step(l,den));mq=max(mq,exp(-ng*ng*0.05)*(1.0-h)*step(0.0,l)*step(l,den));}
		o=tren(mem(mq*0.8*vet_nut,toi,giua,sang,0.6)*co,o);o=tren(vec4(mix(giua,sang,0.7),0.9)*m*co*min(vet_nut,1.0)*0.9,o);}
	float ch=min(exp(-r*r/(R*R*0.05))*1.2,1.0)*co*(1.0-muot(0.34,0.66,t));o=tren(vec4(mix(giua,sang,0.8)*ch,ch*0.80),o);
	// vật: rơi xuống nhanh dần, hoặc trồi lên rồi tan thành hạt
	float s=clamp(t/0.24,0.0,1.0),yv=mix(-dai_vat*0.36-cao_roi*(1.0-s*s),-dai_vat*0.42+dai_vat*0.85*(1.0-ra(t/0.32)),troi_len),tanv=mix(muot(0.34,0.62,t),muot(0.40,0.70,t),troi_len);vec2 q=p-vec2(0.0,yv);vec2 ts=vec2(textureSize(vat,0)),co_=vec2(dai_vat,dai_vat*ts.y/ts.x),v=xoay(-goc_vat*PI2/360.0)*q;
	if(vet_roi>0.0){float e=0.0;for(float i=0.0;i<7.0;i+=1.0){float x=(i/6.0-0.5)*co_.y*0.85,z=bam(i*2.9+1.0).x;e+=exp(-pow(p.x-x,2.0)*0.45)*smoothstep(yv-dai_vat*(0.5+0.7*z),yv,p.y)*(1.0-smoothstep(yv,yv+8.0,p.y));}o=tren(mem(min(e,1.2)*vet_roi*(1.0-troi_len)*(1.0-muot(0.24,0.42,t))*muot(0.02,0.12,t),toi,giua,sang,0.75),o);}
	float nt=texture(nhieu,q*0.013+0.2).r,cv=mix(1.0,smoothstep(tanv*1.1-0.12,tanv*1.1,nt+0.02),step(0.001,tanv))*mix(1.0,1.0-smoothstep(-2.0,3.0,p.y-1.0),troi_len)*mix(1.0-smoothstep(4.0,14.0,p.y),1.0,troi_len);
	float hq=exp(-dot(q,q)/(dai_vat*dai_vat*0.16))*(1.0-tanv);o=tren(mem(hq*0.75,toi,giua,sang,0.6),o);o=tren(ve_vat(v,co_,0.0)*cv*muot(0.0,0.06,t),o);
	if(hat_doc>0.0){float a=0.0,m=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong*7.0+1.0),z2=bam(i*1.3+2.0);float kk=clamp((t-mix(0.24,0.42,troi_len)-0.10*z2.x)/0.62,0.0,1.0),g=z.x*PI2;vec2 c=vec2(cos(g),sin(g)*nghieng)*R*(0.15+0.75*z.y*ra(kk))-vec2(0.0,(20.0+R*0.75*z2.y)*sin(min(kk*0.75,1.0)*3.1416)+troi_len*dai_vat*0.4*(1.0-kk));a+=dom(p-c,1.2+1.8*z2.y)*sin(kk*3.1416);}a=min(a*hat_doc,1.0);o=cong(o,vec4(mix(giua,sang,0.75)*a,a*0.75));}
	COLOR=cuoi(o*cuoi_)*COLOR.a;
}
