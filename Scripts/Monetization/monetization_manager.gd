extends Node
signal rewarded_ad_completed(placement: String)
signal purchase_completed(product_id: String)
var ads_removed: bool = false
func show_interstitial(placement: String) -> void:
	if not ads_removed: print("[Monetization] Interstitial: %s" % placement)
func show_rewarded_ad(placement: String) -> void:
	print("[Monetization] Rewarded: %s" % placement); rewarded_ad_completed.emit(placement)
func purchase_product(product_id: String) -> void:
	if product_id == "remove_ads": ads_removed = true
	purchase_completed.emit(product_id)
