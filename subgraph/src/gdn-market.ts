import { ByteArray, Bytes } from "@graphprotocol/graph-ts";
import {
  CollectionPurchased as CollectionPurchasedEvent,
  GDNMarket,
} from "../generated/GDNMarket/GDNMarket";
import { Purchase, Buyer, Collection, Designer } from "../generated/schema";
import { GDNDesigners } from "../generated/GDNDesigners/GDNDesigners";

export function handleCollectionPurchased(
  event: CollectionPurchasedEvent
): void {
  let market = GDNMarket.bind(event.address);
  let purchase = market.getPurchase(event.params.purchaseId);

  let entity = new Purchase(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  );
  entity.collectionId = event.params.collectionId;
  entity.purchaseId = event.params.purchaseId;
  entity.buyer = event.params.buyer;
  entity.tokenIds = event.params.tokenIds;
  entity.amount = purchase.amount;
  entity.fulfillmentData = purchase.fulfillmentData;
  entity.collection = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.collectionId)
  );
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();

  let buyerEntity = Buyer.load(event.params.buyer);

  if (!buyerEntity) {
    buyerEntity = new Buyer(event.params.buyer);
  }
  let purchases = buyerEntity.purchases;

  if (!purchases) {
    purchases = [];
  }
  purchases.push(event.transaction.hash.concatI32(event.logIndex.toI32()));
  buyerEntity.purchases = purchases;
  buyerEntity.save();

  let collectionEntity = Collection.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );
  if (collectionEntity) {
    let designers = GDNDesigners.bind(
      GDNMarket.bind(event.address).designers()
    );

    let collection = designers.getCollection(event.params.collectionId);

    collectionEntity.tokenIds = collection.tokenIds;

    collectionEntity.save();
    let designerEntity = Designer.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(collectionEntity.designerId))
    );

    if (designerEntity) {
      let designer = designers.getDesigner(designerEntity.designerId);

      designerEntity.w3fReceived = designer.w3fReceived;
      designerEntity.lastActivity = designer.lastActivity;
      designerEntity.totalSales = designer.totalSales;
      designerEntity.uniqueBuyers = designer.uniqueBuyers;
      designerEntity.save();
    }
  }
}
