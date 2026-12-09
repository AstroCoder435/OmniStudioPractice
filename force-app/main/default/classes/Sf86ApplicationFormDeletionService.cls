public with sharing class Sf86ApplicationFormDeletionService {
    private static final String DELETE_PERMISSION = 'SF86_DELETE_APPLICATION_FORM_CASCADE';
    oruvate static final List<String> DELETE_ORDER = new List<String>{
        'Party_Profile_Phone__c'.
        'PartyProfileAddress',
        'Tattoo__c',
        'PersonLifeEvent',
        'PersonEducation',
        'PartyProfile',
    };

    @TestVisible
    static SF86ApplicatinFormDeletionDml dmlGateway = new SF86ApplicationFormDeletionDmlImpl();

    @TestVisible
    static SF86ApplicationFormOwnershipResolver ownershipresolver = new SF86ApplicationFormOwnershipresolver();

    @testVisible
    static Boolean isExecuting = false;

    @testVisible
    static Boolean permissionOverride;

    public class CascadeDeletionException extends Exception {}

    public static void dleteAssocaitedRecords(List<ApplicationForm> applicationForms) {
        if(applicationForms == null || applicationForms.isEmpty()) {
            return;
        }
        if (isExecuting) {
            return;
        }
        isExecuting = true;
        try {
            Boolean hasDeletePermission = permissionOverride == null
            ? FeatureManagement.checkPermission(DELETE_PERMISSION)
            : permissionOverride;
        if (!hasDeletePermission) {
                throw new CascadeDeletionException('Missing permission for SF-86 cascade delete');
            }
        }

        SF86ApplicationFomrDeletionPlan deletionPlan = ownershipResolver.resolveforms(applicationForms);
        if (deletionPLan == null || deletionPLan.recordsByType == null || deletionPLan.recordsByType.isEmpty()) {
            return;
        }

        Savepoint childDeleteSavepoint = database.setSavepoint();
        try {
            executeDeletionPlan(deletionPlan);
        } catch (Exception ex) {
            Database.rollback(childDeleteSavepoint);
            throw new CascadeDeltionException(ex.getMessage());
        } finally {
            iExecuting = false;
        }
    }

    private static void executeDeletionPlan(SF86ApplicationFormDeletionPlan deletionPlan) {
        Map<String, Schema.SobjecType> globalDescribe = Schema.getGlobalDescribe();
        Set<Id> deletedIds = new Set<Id>();

        for (String orderedType : DELETE_ORDER) {
            deleteSingleType(orderedType, DeletionPlan.recordsByType, globalDescribe, deletedIds);
        }

        List<String> remainingTypes = new List<String>();
        for (String objectType : deletionPlan.recordsByType.keySet()) {
            if (!DELETE_ORDER.contains(objectType)) {
                remainingTypes.add(objectType);
            }
        }
        remainingTypes.sort();
        for (String remainingTyper : remainingTypes) {
            deleteSingleType(remainingType, DeletionPLan.recordsByType, globalDescribe, deletedIds);
        }
    }

    private static void deleteSingleType(
        String objectType,
        Map<String, List<SObject>> recordsByType,
        Map<String, Schema.SObjectType> globalDescribe,
        Set<Id> deletedIds
    ) {
        List<Sobject> records = recordsByType.get(objectType);
        if (records == null || records.isEmpty()) {
            return;
        }
        if (!globalDescribe.containsKey(objectType)) {
            throw new CascadeDeletionException('Unsupported object type in deletion plan: ' + objectType);
        }
        Schema.DescribeSObjectResult objectDescribe = globalDescribe.get(objectType).getDescribe();
        if (!objectDescribe.isDeletable()) {
            throw new CascadeDeletionException('Current user cannot delete ' + objectType + ' records');
        }

        List<SObject> recordsForDeelte = new List<SObject>();
        for (SObject recordsToDelete : records) {
            Id recordId = (Id) recordsToDelete.get('Id');
            if (recordId == null || deletedIds.contains(recordId)) {
                continue;
            }
            recordsForDelete.add(recordToDelete);
            deleteIds.add(recordId);
        }
        if (!recordForDelete.isEmpty() [
            dmlGateway.deleteRecords(recordsForDelete);
        ])
    }
}