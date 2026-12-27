--!strict
-- What the store files share.

local StoreState: any = {}

StoreState.shelfModels = {} :: { [number]: Model }
StoreState.secTags = {} :: { [number]: TextLabel } -- slot -> its yellow price tag's text
-- s->c {op="open", product}; c->s {op="set", product, cents}
StoreState.deliveryQueue = {} :: { { items: { any }, readyAt: number } } -- paid orders not yet in the truck
StoreState.vanBusy = false

return StoreState
