shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Xòe gậy: từng cây bung ra như nan quạt quanh cụm khí, dựng lên rồi giáng xuống, bùng đất vàng và các cột sáng.
group_uniforms Hinh;
uniform float so_gay : hint_range(4.0, 20.0, 1) = 14.0; // Số gậy
uniform float dai_gay : hint_range(15.0, 70.0, 1) = 50.0; // Gậy dài
uniform float day_gay : hint_range(0.6, 4.0, 0.1) = 1.7; // Gậy dày
uniform float xoe : hint_range(20.0, 100.0, 1) = 60.0; // Xòe rộng
uniform float cum_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Cụm khí giữa
uniform float dat_no : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất bùng
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.40, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.98, 0.80, 0.30); // Màu gậy
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.66); // Màu sáng
uniform vec3 mau_khi : source_color = vec3(0.56, 0.86, 0.92); // Màu khí
uniform vec3 mau_dat : source_color = vec3(0.90, 0.88, 0.06); // Màu đất bùng
group_uniforms;

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,8.0);vec4 o=vec4(0.0);float nx=texture(nhieu,p*0.014).r*0.55+texture(nhieu,p*0.036).r*0.45,r=length(p),a=atan(p.y,p.x),sg=texture(nhieu,vec2(a*0.6366,0.6)).r;
	// tia khí vàng lục xòe dưới gậy
	float vk=smoothstep(0.12,0.34,t)*(1.0-smoothstep(0.58,0.72,t)),k=(1.0-smoothstep(0.45,1.0,r/(34.0+20.0*sg)))*smoothstep(4.0,14.0,r)*(0.35+0.9*sg)*vk*cum_khi;o=vec4(mix(mau_dat*0.72,giua,0.25),0.7)*k*0.62;
	// cụm khí lam, đốm cam ở lõi
	float c=0.0,cc=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.9+1.0);vec2 q=p-vec2((z.x-0.5)*62.0,-14.0+(z.y-0.5)*34.0+abs(z.x-0.5)*-22.0)*(0.75+0.35*sin(t*5.0+z2.x*6.0));float co=3.0+6.5*z2.y;c+=exp(-dot(q,q)/(co*co));}
	vec2 lo=p+vec2(0.0,-3.0);cc=exp(-dot(lo,lo)/70.0);float sk=smoothstep(0.0,0.06,t)*(1.0-smoothstep(0.56,0.70,t))*cum_khi;o=cong(o,vec4(mix(mau_khi,vec3(1.0),smoothstep(0.6,1.3,c)),0.75)*min(c,1.0)*sk*0.85);o=cong(o,vec4(1.0,0.50,0.14,0.8)*cc*sk);
	// nan gậy: xòe dần từ phải dưới, đủ vòng rồi dựng đứng, giáng xuống
	float dung_=smoothstep(0.52,0.68,t),roi=smoothstep(0.70,0.80,t);
	for(float i=0.0;i<so_gay;i+=1.0){float u=(i+0.5)/so_gay,hi=smoothstep(u*0.34,u*0.34+0.05,t)*(1.0-smoothstep(0.78,0.90,t));if(hi<=0.0)continue;float g=0.55+min(u,t/0.36)*PI2;vec2 v=vec2(cos(g),sin(g)*0.80),goc=v*xoe*0.52,dau=v*(xoe*0.52+dai_gay);
		vec2 cg=vec2(cos(g)*xoe*0.80,sin(g)*xoe*0.36-46.0*(1.0-roi)),cd=cg+vec2(cos(g)*5.0,-dai_gay*0.92);goc=mix(goc,cg,dung_);dau=mix(dau,cd,dung_);
		vec2 w=dau-goc;float x=clamp(dot(p-goc,w)/dot(w,w),0.0,1.0),d=length(p-goc-w*x),m=(1.0-smoothstep(day_gay-0.5,day_gay+0.8,d))*hi;o=cong(o,vec4(giua,0.5)*exp(-max(d-day_gay,0.0)*0.5)*0.22*hi);o=tren(vec4(mix(mix(toi,giua,0.35+0.65*x),sang,(1.0-smoothstep(0.0,day_gay,d))*0.65),0.95)*m,o);}
	// giáng xuống: đất vàng tung, cột sáng kéo lên
	float s=clamp((t-0.72)/0.28,0.0,1.0);if(t>0.72){float tat=1.0-smoothstep(0.55,1.0,s);vec2 q=p/vec2(1.0,0.62)-vec2(0.0,12.0);float R=30.0+30.0*ra(s*1.5),m=1.0-smoothstep(0.55,1.0,length(q)/R+(0.5-nx)*0.95),f=0.0;m*=smoothstep(0.10,0.36,length(q)/R);o=tren(vec4(mix(mau_dat*0.75,mix(mau_dat,sang,0.5),smoothstep(0.45,0.75,nx)),0.85)*m*tat*dat_no*0.85,o);
		for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+7.0),z2=bam(i*4.7+3.0);float g=z.x*PI2;f+=dom(p-vec2(cos(g),sin(g)*0.55)*R*(0.7+0.7*z.y)-vec2(0.0,6.0-10.0*sin(s*3.1416)),0.8+1.0*z2.x);}f=min(f,1.0)*tat*dat_no;o=cong(o,vec4(mix(mau_dat,sang,0.3)*f,f*0.8));
		float cs=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.7+2.0);float x=p.x-(z.x-0.5)*48.0;cs+=exp(-x*x*(0.5+1.2*z.y))*smoothstep(12.0,-6.0,p.y)*(1.0-smoothstep(50.0,96.0,-p.y+z.y*24.0));}cs=min(cs,1.0)*(1.0-smoothstep(0.45,1.0,s))*cot_sang;o=cong(o,vec4(mix(mau_dat,sang,0.45)*cs,cs*0.6)*0.72);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
