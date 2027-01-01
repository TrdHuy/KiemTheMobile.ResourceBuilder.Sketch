shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gai xương độc đâm từ đất lên: gai dài ngắn mọc lộn xộn quanh vòng, ngọn vàng lục, gốc cam trồi ra sau cùng. Đất nứt và văng sạn,
// khí độc lục âm ỉ giữa các gai, bụi lục bốc lên; cuối cùng gai ngả xanh rồi tan.
group_uniforms Hinh;
uniform float dai_gai : hint_range(0.5, 1.6, 0.01) = 1.0; // Gai dài
uniform float day_gai : hint_range(0.5, 2.0, 0.01) = 1.0; // Gai dày
uniform float cong_gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai cong
uniform float moc_nhanh : hint_range(0.5, 2.0, 0.01) = 1.0; // Gai mọc nhanh
uniform float khi_doc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí độc
uniform float bui_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi lục bốc lên
uniform float dat_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất nứt, sạn văng

group_uniforms Mau;
uniform vec3 goc_gai : source_color = vec3(0.80, 0.42, 0.03); // Màu gốc gai
uniform vec3 than_gai : source_color = vec3(0.80, 0.84, 0.04); // Màu thân gai
uniform vec3 ngon_gai : source_color = vec3(0.80, 1.0, 0.14); // Màu ngọn gai
uniform vec3 mau_khi : source_color = vec3(0.01, 0.34, 0.02); // Màu khí độc
uniform vec3 mau_bui : source_color = vec3(0.06, 0.72, 0.08); // Màu bụi lục
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
// một cái gai: g gốc, n ngọn; trồi dần nên ngọn luôn lộ trước, gốc cam lộ sau
vec4 gai(vec4 o,vec2 p,vec2 g,vec2 n,float w0,float dam,float i){w0*=1.12;
	vec2 z=bam(i*3.7+hat_giong),v=n-g;float L0=length(v);v/=L0;L0*=dai_gai;vec2 e=vec2(-v.y,v.x);
	float k=clamp((t*moc_nhanh+0.11-0.06*z.x)/0.46,0.0,1.0);k=1.0-pow(1.0-k,1.9);float L=L0*k*(1.0+0.05*sin(k*3.1416));vec2 q=p-g;float x=dot(q,v);if(x<-5.0||x>L+1.0)return o;
	float u=clamp((L-x)/L0,0.0,1.0),h=clamp(x/max(L,1.0),0.0,1.0),b=(z.y-0.5)*0.14*L0*cong_gai,y=dot(q,e)-b*h*h,w=(w0*day_gai*pow(u,0.85)+0.12)*(1.0+0.07*sin(u*26.0+i*2.0));
	float chan=x+1.6*(1.0-pow(min(abs(y)/max(w,0.5),1.0),2.0)),a=(1.0-smoothstep(w-0.35,w+0.55,abs(y)))*smoothstep(-0.7,0.5,chan)*smoothstep(0.0,0.04,k);
	float s=clamp(y/max(w,0.3)*(e.x<0.0?1.0:-1.0),-1.0,1.0),sang_=0.5-0.5*s,hat=min_hat(q/1.7+i*9.3);
	vec3 m=mix(mix(ngon_gai,than_gai,smoothstep(0.12,0.50,u)),goc_gai,smoothstep(0.56,0.90,u+0.22*(hat-0.5)));m*=mix(0.56,1.14,smoothstep(0.08,0.72,sang_));m+=vec3(0.24,0.22,0.08)*exp(-pow((s+0.36)/0.20,2.0))*(1.0-0.45*u);
	m*=1.0-0.14*smoothstep(0.62,0.85,hat)*smoothstep(0.35,0.9,u);m=mix(m,m*vec3(0.55,0.62,0.9)*0.55+vec3(0.04,0.20,0.03),smoothstep(0.52,0.76,t));m=mix(m*0.62+mau_khi*0.25,m,dam);
	return tren(vec4(m,1.0)*a*mix(0.55,1.0,dam),o);
}
void fragment(){
	vec2 p=diem(UV)+vec2(-1.0,14.0),c=p-vec2(0.0,33.0),d=c/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),tat=1.0-smoothstep(0.66,0.97,t);vec4 o=vec4(0.0);
	// bóng đất và khí độc âm ỉ, rìa loang không đều
	float no=smoothstep(0.02,0.30,t)*(1.0-0.65*smoothstep(0.40,0.72,t)),loang=may(p/15.0+vec2(0.0,t*2.2)),tam_=exp(-pow(length((p-vec2(0.0,24.0))/vec2(41.0,29.0)),2.6)*(1.25-0.7*loang));
	o=vec4(mau_khi*0.35,0.80)*exp(-pow(r/31.0,3.0))*0.62*smoothstep(0.0,0.2,t)*khi_doc;
	o=tren(vec4(mau_khi,0.72)*tam_*(0.45+0.85*loang)*no*0.72*min(khi_doc,1.3),o);o=cong(o,vec4(mau_bui*0.5,0.3)*exp(-pow(length((p-vec2(0.0,20.0))/vec2(56.0,40.0)),4.0))*(0.5+0.7*loang)*0.26*no*khi_doc);
	// vành khí mỏng lan một nhịp khi gai vươn hết
	float kv=clamp((t-0.26)/0.26,0.0,1.0);o=cong(o,vec4(mix(mau_bui,ngon_gai,0.35),0.4)*exp(-pow((r-mix(22.0,62.0,kv))/7.0,2.0))*sin(kv*3.1416)*0.12*khi_doc);
	// đất nứt tỏa từ tâm, sạn văng lúc gai trồi
	float ne=abs(min_hat(vec2(cos(a),sin(a))*4.5+vec2(r*0.05,9.0))-0.5),nut=(1.0-smoothstep(0.012,0.05,ne))*smoothstep(4.0,10.0,r)*(1.0-smoothstep(24.0,40.0,r))*(1.0-smoothstep(0.30,0.62,t))*min(dat_nut,1.0);o=tren(vec4(vec3(0.0,0.05,0.01),0.85)*nut*0.80,o);
	for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+20.0),z2=bam(i*4.3+31.0);float k=clamp((t+0.05)/(0.26+0.16*z2.x),0.0,1.0),g=(i+z.x)/26.0*PI2;vec2 s=vec2(cos(g),sin(g)*0.60)*mix(12.0+12.0*z.y,30.0+14.0*z.y,ra(k))+vec2(0.0,33.0-(7.0+13.0*z2.y)*sin(k*3.1416)),q=p-s;float l=length(q*vec2(0.8+0.4*z.x,1.1)),ss=0.8+0.9*z2.x;o=tren(vec4(mix(vec3(0.03,0.07,0.03),vec3(0.24,0.44,0.16),smoothstep(0.4,-0.6,q.y/ss)),1.0)*(1.0-smoothstep(ss*0.6,ss+0.35,l))*(1.0-smoothstep(0.75,1.0,k))*0.92*min(dat_nut,1.2),o);}
	vec4 nen=o;o=vec4(0.0);
	o=gai(o,p,vec2(0.0,12.0),vec2(-1.0,-14.0),1.9,0.34,1.0);
	o=gai(o,p,vec2(6.0,14.0),vec2(5.0,-9.0),1.7,0.30,2.0);
	o=gai(o,p,vec2(-6.5,16.5),vec2(-24.5,-17.5),3.0,0.72,3.0);
	o=gai(o,p,vec2(15.4,16.5),vec2(23.6,-24.0),3.5,1.00,4.0);
	o=gai(o,p,vec2(21.0,18.6),vec2(44.0,6.0),1.6,1.00,5.0);
	o=gai(o,p,vec2(-18.0,22.0),vec2(-63.5,-11.5),3.1,1.00,6.0);
	o=gai(o,p,vec2(25.0,20.5),vec2(33.4,-12.4),3.4,1.00,7.0);
	o=gai(o,p,vec2(19.0,27.5),vec2(56.0,30.7),2.1,1.00,8.0);
	o=gai(o,p,vec2(-18.0,31.0),vec2(-24.0,-8.6),3.1,1.00,9.0);
	o=gai(o,p,vec2(-22.0,35.8),vec2(-49.6,36.8),1.4,1.00,10.0);
	o=gai(o,p,vec2(15.4,40.5),vec2(29.0,27.5),2.7,1.00,11.0);
	o=gai(o,p,vec2(14.0,40.8),vec2(30.5,41.4),1.5,1.00,12.0);
	o=gai(o,p,vec2(6.5,39.3),vec2(21.0,53.0),2.3,1.00,13.0);
	o=gai(o,p,vec2(-5.6,41.7),vec2(-16.5,56.6),1.5,1.00,14.0);
	o=gai(o,p,vec2(-14.5,43.7),vec2(-26.0,28.0),3.3,1.00,15.0);
	o=gai(o,p,vec2(2.4,48.5),vec2(3.4,17.0),3.6,1.00,16.0);
	o=tren(net_chung(o,1.0,1.0,1.0),nen); // nét toon và viền chỉ ăn vào gai
	// bụi lục bốc lên giữa vòng gai
	float f=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+50.0),z2=bam(i*5.3+61.0);float k=clamp((t-0.02-0.16*z2.x)/0.40,0.0,1.0);vec2 s=vec2((z.x-0.5)*mix(34.0,58.0,k),30.0+14.0*(z.y-0.5)-(18.0+44.0*z2.y)*ra(k));vec2 q=p-s;f+=exp(-dot(q,q)/(0.5+0.9*z.y))*smoothstep(0.0,0.10,k)*(1.0-smoothstep(0.55,1.0,k));}
	o=cong(o,vec4(mau_bui,0.8)*min(f,1.0)*0.85*bui_luc);
	COLOR=cuoi(o*tat)*COLOR.a;
}
