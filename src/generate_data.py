"""Generate deterministic, fictional legacy warehouse rows (default 50k)."""
import argparse, csv, random
from datetime import date, timedelta
from pathlib import Path

FIELDS = ['id','record_date','platform','campaign_name','ad_spend','impressions','clicks','lead_id','lead_name','lead_phone','lead_email','lead_created_at','order_id','order_date','customer_state','product_sku','product_name','category_path','qty','unit_price','gst_percent','order_total','payment_mode','order_status']
def main():
    p=argparse.ArgumentParser(); p.add_argument('--rows',type=int,default=50000); p.add_argument('--output',default='data/legacy.csv'); p.add_argument('--seed',type=int,default=42); a=p.parse_args(); r=random.Random(a.seed)
    Path(a.output).parent.mkdir(parents=True,exist_ok=True)
    platforms=['Meta','Google','Meta Ads','Instagram']; states=['Maharashtra','Karnataka','Delhi','Gujarat']; paths=['Men > Shirts > Linen','Women > Dresses > Cotton','Men > Trousers > Denim']
    daily_metrics={}
    with open(a.output,'w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=FIELDS); w.writeheader()
        for i in range(1,a.rows+1):
            day=date(2026,1,1)+timedelta(days=r.randrange(300)); campaign=f"{r.choice(['Summer','Festive','Always On'])} {r.choice(['Search','Social','Retargeting'])}"; lid=f'L{r.randrange(max(1,a.rows//3)):06d}'; oid=f'O{i:07d}' if r.random()<.62 else ''
            qty=r.randint(1,4); price=r.choice([799,1199,1499,1999,2499]); platform_label=r.choice(platforms); canonical='Meta' if 'meta' in platform_label.lower() or platform_label=='Instagram' else 'Google';
            # Daily ad measures are stable for a canonical campaign/date, so repeated order rows expose duplication.
            metric_key=(day,campaign,canonical);
            if metric_key not in daily_metrics:
                imp=r.randint(0,50000); daily_metrics[metric_key]=(round(r.uniform(150,1200),2),imp,r.randint(0,min(1200,imp)))
            spend,impr,clicks=daily_metrics[metric_key]
            # Deliberate defects: text numerics, null identifiers, spelling variants, packed category, repeated daily spend, invalid dates/emails.
            rec={'id':i,'record_date':day.isoformat(),'platform':platform_label,'campaign_name':campaign,'ad_spend':spend,'impressions':str(impr),'clicks':str(clicks),'lead_id':lid,'lead_name':f'Customer {lid[-4:]}','lead_phone':f'+91{(7000000000 + r.randrange(max(1,a.rows//4))):010d}','lead_email':f'{lid.lower()}@example.test','lead_created_at':f'{day.isoformat()}T{r.randrange(24):02d}:00:00+05:30','order_id':oid,'order_date':(day+timedelta(days=r.randrange(0,15))).isoformat() if oid else '', 'customer_state':r.choice(states),'product_sku':f'SKU-{r.randrange(1,31):03d}','product_name':f'Garment {r.randrange(1,31)}','category_path':r.choice(paths),'qty':str(qty),'unit_price':price,'gst_percent':r.choice(['5','12','18','GST 12%']),'order_total':round(qty*price*1.12,2) if oid else 0,'payment_mode':r.choice(['UPI','Card','COD']),'order_status':r.choice(['paid','shipped','cancelled','returned']) if oid else ''}
            if i%997==0: rec['record_date']='not-a-date'
            if i%991==0: rec['impressions']='unknown'
            if i%887==0: rec['lead_email']='bad-email'
            if i%719==0: rec['lead_id']=''
            if i%613==0: rec['category_path']='Men>Shirts> Linen'
            if i%431==0: rec['clicks']=str(int(rec['impressions'])+5) if rec['impressions'].isdigit() else '5'
            w.writerow(rec)
    print(f'Wrote {a.rows:,} rows to {a.output} (seed={a.seed})')
if __name__=='__main__': main()
