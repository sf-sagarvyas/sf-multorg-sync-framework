/**
 * SyncEventPublisher
 * Publishes Platform Events to trigger cross-org record sync.
 * Called from triggers or process automations on the SOURCE org.
 * Author: Sagar Vyas | sf-sagarvyas
 */
public with sharing class SyncEventPublisher {

    public static void publishSync(String objectApiName, List<SObject> records, String operation) {
        List<RecordSyncEvent__e> events = new List<RecordSyncEvent__e>();
        String sourceOrgId = UserInfo.getOrganizationId();

        List<SyncConfig__mdt> configs = [
            SELECT TargetOrgId__c, TargetEndpoint__c, FieldMappingJSON__c
            FROM SyncConfig__mdt
            WHERE SourceObjectApiName__c = :objectApiName AND IsActive__c = true
        ];

        if (configs.isEmpty()) return;

        for (SObject rec : records) {
            for (SyncConfig__mdt cfg : configs) {
                RecordSyncEvent__e evt = new RecordSyncEvent__e();
                evt.SourceOrgId__c    = sourceOrgId;
                evt.TargetOrgId__c    = cfg.TargetOrgId__c;
                evt.ObjectApiName__c  = objectApiName;
                evt.RecordId__c       = (String) rec.get('Id');
                evt.OperationType__c  = operation; // INSERT, UPDATE, DELETE
                evt.PayloadJSON__c    = JSON.serialize(rec);
                evt.CorrelationId__c  = generateUUID();
                evt.RetryCount__c     = 0;
                events.add(evt);
            }
        }

        List<Database.SaveResult> results = EventBus.publish(events);
        SyncLogger.logPublishResults(results, events);
    }

    private static String generateUUID() {
        Blob b = Crypto.generateAesKey(128);
        String h = EncodingUtil.convertToHex(b);
        return h.substring(0,8) + '-' + h.substring(8,12) + '-' + h.substring(12,16)
             + '-' + h.substring(16,20) + '-' + h.substring(20,32);
    }
}
