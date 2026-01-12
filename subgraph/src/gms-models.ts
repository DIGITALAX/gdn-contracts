import { BigInt, ByteArray, Bytes, store } from "@graphprotocol/graph-ts";
import {
  ModelRegistered as ModelRegisteredEvent,
  ModelTransfered as ModelTransferedEvent,
  ModelUpdated as ModelUpdatedEvent,
  ModelDeleted as ModelDeletedEvent,
  CollectionCreated as CollectionCreatedEvent,
  CollectionDeleted as CollectionDeletedEvent,
  GMSModels,
} from "../generated/GMSModels/GMSModels";
import { Model, GMSCollection, Designer } from "../generated/schema";
import {
  ModelMetadata as ModelMetadataTemplate,
  CollectionMetadata as CollectionMetadataTemplate,
} from "../generated/templates";

export function handleModelRegistered(event: ModelRegisteredEvent): void {
  let entity = new Model(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.modelId))
  );
  entity.wallet = event.params.model;
  entity.modelId = event.params.modelId;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  let models = GMSModels.bind(event.address);
  let model = models.getModel(event.params.modelId);

  entity.w3fClaimed = model.w3fClaimed;
  entity.collectionsMinted = model.collectionsMinted;
  entity.totalSales = model.totalSales;
  entity.active = model.active;
  entity.uri = model.uri;

  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    ModelMetadataTemplate.create(ipfsHash);
  }

  entity.save();
}

export function handleModelTransfered(event: ModelTransferedEvent): void {
  let entity = Model.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.modelId))
  );

  if (entity) {
    entity.wallet = event.params.newWallet;
    entity.save();
  }
}

export function handleModelUpdated(event: ModelUpdatedEvent): void {
  let entity = Model.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.modelId))
  );

  if (entity) {
    entity.uri = event.params.uri;

    let ipfsHash = (entity.uri as string).split("/").pop();
    if (ipfsHash != null) {
      entity.metadata = ipfsHash;
      ModelMetadataTemplate.create(ipfsHash);
    }

    entity.save();
  }
}

export function handleModelDeleted(event: ModelDeletedEvent): void {
  let entity = Model.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.modelId))
  );

  if (entity) {
    entity.active = false;
    entity.save();
  }
}

export function handleGMSCollectionCreated(
  event: CollectionCreatedEvent
): void {
  let entity = new GMSCollection(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );
  entity.modelId = event.params.modelId;
  entity.collectionId = event.params.collectionId;
  entity.collectionContract = event.address as Bytes;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  let models = GMSModels.bind(event.address);
  let collection = models.getCollection(event.params.collectionId);

  entity.modelWallet = collection.modelWallet;
  entity.amount = collection.amount;
  entity.price = collection.price;
  entity.soldTokens = collection.soldTokens;
  entity.uri = collection.uri;
  entity.designerIds = collection.designerIds;

  let designerRefs: Bytes[] = [];
  for (let i = 0; i < collection.designerIds.length; i++) {
    let designerId = collection.designerIds[i];
    let designerBytes = Bytes.fromByteArray(ByteArray.fromBigInt(designerId));
    designerRefs.push(designerBytes);
  }
  entity.designers = designerRefs;

  entity.modelProfile = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.modelId)
  );

  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    CollectionMetadataTemplate.create(ipfsHash);
  }

  entity.save();

  let modelEntity = Model.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.modelId))
  );

  if (modelEntity) {
    let colls = modelEntity.collections;

    if (!colls) {
      colls = [];
    }

    let alreadyExists = false;
    for (let i = 0; i < colls.length; i++) {
      if (colls[i].equals(entity.id)) {
        alreadyExists = true;
        break;
      }
    }

    if (!alreadyExists) {
      colls.push(entity.id);
    }

    modelEntity.collections = colls;
    modelEntity.save();
  }
}

export function handleGMSCollectionDeleted(
  event: CollectionDeletedEvent
): void {
  store.remove(
    "GMSCollection",
    Bytes.fromByteArray(
      ByteArray.fromBigInt(event.params.collectionId)
    ).toHexString()
  );
}
