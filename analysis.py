# Reproduce the Olist case study. Dependencies: pandas and matplotlib.
import argparse, re
from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt

FILES={"orders":"olist_orders_dataset.csv","customers":"olist_customers_dataset.csv","items":"olist_order_items_dataset.csv","payments":"olist_order_payments_dataset.csv","reviews":"olist_order_reviews_dataset.csv","products":"olist_products_dataset.csv","sellers":"olist_sellers_dataset.csv","translation":"product_category_name_translation.csv"}
DATE_COLS={"orders":["order_purchase_timestamp","order_approved_at","order_delivered_carrier_date","order_delivered_customer_date","order_estimated_delivery_date"],"items":["shipping_limit_date"],"reviews":["review_creation_date","review_answer_timestamp"]}
def load(folder):
    return {k:pd.read_csv(Path(folder)/v,parse_dates=DATE_COLS.get(k,[]),low_memory=False) for k,v in FILES.items()}
def save(df,out,name): df.to_csv(Path(out)/name,index=False)
def run(t,out):
    out=Path(out);out.mkdir(parents=True,exist_ok=True)
    orders=t['orders'].merge(t['customers'][['customer_id','customer_unique_id','customer_state']],on='customer_id',how='left')
    io=t['items'].groupby('order_id',as_index=False).agg(revenue_brl=('price','sum'),freight_brl=('freight_value','sum'),items=('order_item_id','count'))
    ro=t['reviews'].groupby('order_id',as_index=False).agg(review_score=('review_score','mean'))
    orders=orders.merge(io,on='order_id',how='left').merge(ro,on='order_id',how='left')
    d=orders[(orders.order_status=='delivered')&orders.order_delivered_customer_date.notna()&orders.order_purchase_timestamp.notna()].copy()
    d['delay_days']=(d.order_delivered_customer_date-d.order_estimated_delivery_date).dt.total_seconds()/86400;d['late']=d.delay_days>0;d['revenue_brl']=d.revenue_brl.fillna(0)
    d=d.sort_values(['order_purchase_timestamp','order_id']);g=d.groupby('customer_unique_id')
    c=g.agg(orders=('order_id','nunique'),first_purchase=('order_purchase_timestamp','min'),last_purchase=('order_purchase_timestamp','max'),revenue_brl=('revenue_brl','sum'),state=('customer_state','first')).reset_index()
    c['days_to_second_purchase']=g.order_purchase_timestamp.apply(lambda s:(s.iloc[1]-s.iloc[0]).total_seconds()/86400 if len(s)>1 else float('nan')).values
    asof=d.order_purchase_timestamp.max();c['recency_days']=(asof-c.last_purchase).dt.days
    c['segment']='One-time / dormant';c.loc[(c.orders==1)&(c.recency_days<=90),'segment']='New / recent one-time';c.loc[c.orders>1,'segment']='Repeat / at-risk';c.loc[(c.orders>=2)&(c.recency_days<=180),'segment']='Loyal / recent repeat';c.loc[(c.orders>=4)&(c.recency_days<=90),'segment']='Champions';save(c,out,'customer_rfm.csv')
    save(c.groupby('segment',as_index=False).agg(customers=('customer_unique_id','nunique'),revenue_brl=('revenue_brl','sum')),out,'rfm_segments.csv')
    mature=c[c.first_purchase+pd.Timedelta(days=90)<=asof].copy();c['cohort_month']=c.first_purchase.dt.to_period('M').astype(str);mature['cohort_month']=mature.first_purchase.dt.to_period('M').astype(str)
    cohorts=c.groupby('cohort_month',as_index=False).agg(acquired_customers=('customer_unique_id','nunique'),ever_repeated=('orders',lambda s:int((s>1).sum())))
    ret=mature.assign(retained_90d=mature.days_to_second_purchase.le(90)).groupby('cohort_month',as_index=False).agg(mature_90d_customers=('customer_unique_id','nunique'),retained_90d=('retained_90d','sum'));cohorts=cohorts.merge(ret,on='cohort_month',how='left').fillna({'mature_90d_customers':0,'retained_90d':0});cohorts['retention_90d_pct']=100*cohorts.retained_90d/cohorts.mature_90d_customers.replace(0,pd.NA);save(cohorts,out,'cohort_retention.csv')
    state=d.groupby('customer_state',as_index=False).agg(delivered_orders=('order_id','nunique'),late_orders=('late','sum'),avg_delay_days=('delay_days','mean'),avg_review=('review_score','mean'));state['late_rate_pct']=100*state.late_orders/state.delivered_orders;save(state.sort_values('late_rate_pct',ascending=False),out,'delivery_by_state.csv')
    si=d[['order_id','late']].merge(t['items'][['order_id','seller_id','price']],on='order_id');seller=si.groupby('seller_id',as_index=False).agg(delivered_orders=('order_id','nunique'),items=('order_id','size'),late_items=('late','sum'),revenue_brl=('price','sum'));seller['late_item_rate_pct']=100*seller.late_items/seller.items;save(seller[seller.delivered_orders>=20].sort_values('late_item_rate_pct',ascending=False),out,'seller_performance.csv')
    p=t['products'].merge(t['translation'],on='product_category_name',how='left');ci=t['items'].merge(p[['product_id','product_category_name','product_category_name_english']],on='product_id',how='left').merge(ro,on='order_id',how='left');ci['category']=ci.product_category_name_english.fillna(ci.product_category_name).fillna('Unknown');cat=ci.groupby('category',as_index=False).agg(orders=('order_id','nunique'),items=('order_id','size'),revenue_brl=('price','sum'),freight_brl=('freight_value','sum'),avg_review=('review_score','mean'));save(cat.sort_values('revenue_brl',ascending=False),out,'category_performance.csv')
    pay=t['payments'].groupby('payment_type',as_index=False).agg(transactions=('order_id','size'),payment_value_brl=('payment_value','sum'));save(pay.sort_values('payment_value_brl',ascending=False),out,'payment_mix.csv')
    scores=ro.assign(review_score=ro.review_score.round().astype('Int64')).groupby('review_score',as_index=False).size().rename(columns={'size':'orders'});scores['share_pct']=100*scores.orders/scores.orders.sum();save(scores,out,'rating_distribution.csv')
    rules={'Product condition / quality':r'defeit|quebr|qualidade|danific|funcion|produto','Delivery / late arrival':r'atras|demor|entrega|correio|prazo|chegou|transport','Missing / incorrect item':r'falt|incomplet|errad|peça|peca|pedido veio','Seller / support communication':r'vendedor|atendimento|responde|contato|suporte'};tags={}
    low=t['reviews'][(t['reviews'].review_score<=2)&t['reviews'].review_comment_message.fillna('').str.strip().ne('')]
    for text in low.review_comment_message.astype(str):
        matched=False
        for theme,pattern in rules.items():
            if re.search(pattern,text.lower()):tags[theme]=tags.get(theme,0)+1;matched=True
        if not matched:tags['Other / unclassified']=tags.get('Other / unclassified',0)+1
    pd.DataFrame([{'theme':k,'low_rating_comments':v,'method':'Rule-based Portuguese keyword tags; multi-label; requires human review'} for k,v in tags.items()]).to_csv(out/'review_themes.csv',index=False)
    rate90=100*mature.days_to_second_purchase.le(90).mean();kpi=pd.DataFrame([('Delivered orders',len(d),'orders'),('Unique delivered customers',c.customer_unique_id.nunique(),'customers'),('Ever-repeat customer rate',100*(c.orders>1).mean(),'percent'),('Repeat customers',int((c.orders>1).sum()),'customers'),('Mature 90-day repeat rate',rate90,'percent'),('Mean days to second purchase',c.days_to_second_purchase.mean(),'days'),('Late delivery rate',100*d.late.mean(),'percent'),('Mean delivery delay',d.delay_days.mean(),'days'),('Avg review, on-time',d.loc[~d.late,'review_score'].mean(),'stars'),('Avg review, late',d.loc[d.late,'review_score'].mean(),'stars'),('Average order value',d.revenue_brl.mean(),'BRL')],columns=['metric','value','unit']);save(kpi,out,'kpi_summary.csv')
    kpi[kpi.metric.isin(['Ever-repeat customer rate','Late delivery rate'])].set_index('metric').value.plot(kind='bar',color=['#168C8C','#D99235']);plt.ylabel('Percent');plt.tight_layout();plt.savefig(out/'headline_indicators.png',dpi=160);plt.close()
    state.sort_values('late_rate_pct').tail(10).plot(x='customer_state',y='late_rate_pct',kind='barh',legend=False,color='#C65B45');plt.xlabel('Late delivery rate (%)');plt.tight_layout();plt.savefig(out/'late_rate_by_state.png',dpi=160);plt.close()
    return kpi
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--input',type=Path,default=Path('data/raw'));p.add_argument('--output',type=Path,default=Path('data/rebuilt'));a=p.parse_args();print(run(load(a.input),a.output).to_string(index=False))
