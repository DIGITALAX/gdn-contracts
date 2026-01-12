import { ByteArray, Bytes } from "@graphprotocol/graph-ts";
import {
  CollectionPurchased as CollectionPurchasedEvent,
  GMSMarket,
} from "../generated/GMSMarket/GMSMarket";
import { GMSPurchase, Buyer, GMSCollection, Model, Designer } from "../generated/schema";
import { GMSModels } from "../generated/GMSMarket/GMSModels";
import { GDNDesigners } from "../generated/GMSMarket/GDNDesigners";

export function handleGMSCollectionPurchased(
  event: CollectionPurchasedEvent
): void {
  let market = GMSMarket.bind(event.address);
  let purchase = market.getPurchase(event.params.purchaseId);

  let entity = new GMSPurchase(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  );
  entity.collectionId = event.params.collectionId;
  entity.purchaseId = event.params.purchaseId;
  entity.buyer = event.params.buyer;
  entity.tokenId = event.params.tokenId;
  entity.price = purchase.price;
  entity.timestamp = purchase.timestamp;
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

  let collectionEntity = GMSCollection.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );
  if (collectionEntity) {
    let models = GMSModels.bind(GMSMarket.bind(event.address).models());

    let collection = models.getCollection(event.params.collectionId);

    collectionEntity.soldTokens = collection.soldTokens;

    collectionEntity.save();

    let modelEntity = Model.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(collectionEntity.modelId))
    );

    if (modelEntity) {
      let model = models.getModel(modelEntity.modelId);

      modelEntity.w3fClaimed = model.w3fClaimed;
      modelEntity.totalSales = model.totalSales;
      modelEntity.save();
    }

    let designers = GDNDesigners.bind(
      GMSMarket.bind(event.address).gdnDesigners()
    );

    for (let i = 0; i < collectionEntity.designerIds.length; i++) {
      let designerId = collectionEntity.designerIds[i];
      let designerEntity = Designer.load(
        Bytes.fromByteArray(ByteArray.fromBigInt(designerId))
      );

      if (designerEntity) {
        let designer = designers.getDesigner(designerId);

        designerEntity.w3fReceived = designer.w3fReceived;
        designerEntity.lastActivity = designer.lastActivity;
        designerEntity.totalSales = designer.totalSales;
        designerEntity.uniqueBuyers = designer.uniqueBuyers;
        designerEntity.save();
      }
    }
  }
}
