--!nocheck
-- PurchaseService: MarketplaceService plumbing for milestone 5.
-- No product IDs are invented. The owner must create real products and fill
-- PRODUCTS with id -> { kind, amount, duration }. Until then nothing is for
-- sale and ProcessReceipt never grants anything.
local MarketplaceService = game:GetService("MarketplaceService")

local PurchaseService = {}

-- Keep this empty. Do not add placeholder numeric ids: a wrong id would sell
-- the wrong product or nothing at all.
PurchaseService.PRODUCTS = {}

function PurchaseService.GetProduct(productId)
	return PurchaseService.PRODUCTS[productId]
end

function PurchaseService.ProcessReceipt(receiptInfo)
	-- Unknown or unconfigured product: do not grant, do not consume.
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function PurchaseService.Start()
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		return PurchaseService.ProcessReceipt(receiptInfo)
	end
end

return PurchaseService
