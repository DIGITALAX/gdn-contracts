import {
  CollectionCreated as CollectionCreatedEvent,
  CollectionUpdated as CollectionUpdatedEvent,
  DesignerDeleted as DesignerDeletedEvent,
  DesignerRegistered as DesignerRegisteredEvent,
  DesignerURI as DesignerURIEvent,
  DropCreated as DropCreatedEvent
} from "../generated/GDNDesigners/GDNDesigners"
import {
  CollectionCreated,
  CollectionUpdated,
  DesignerDeleted,
  DesignerRegistered,
  DesignerURI,
  DropCreated
} from "../generated/schema"

export function handleCollectionCreated(event: CollectionCreatedEvent): void {
  let entity = new CollectionCreated(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.dropId = event.params.dropId
  entity.collectionId = event.params.collectionId

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleCollectionUpdated(event: CollectionUpdatedEvent): void {
  let entity = new CollectionUpdated(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.collectionId = event.params.collectionId
  entity.tokenIds = event.params.tokenIds

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleDesignerDeleted(event: DesignerDeletedEvent): void {
  let entity = new DesignerDeleted(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.designerId = event.params.designerId

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleDesignerRegistered(event: DesignerRegisteredEvent): void {
  let entity = new DesignerRegistered(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.designer = event.params.designer
  entity.designerId = event.params.designerId

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleDesignerURI(event: DesignerURIEvent): void {
  let entity = new DesignerURI(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.designerId = event.params.designerId
  entity.uri = event.params.uri

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleDropCreated(event: DropCreatedEvent): void {
  let entity = new DropCreated(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.dropId = event.params.dropId

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}
