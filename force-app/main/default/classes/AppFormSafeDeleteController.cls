public with sharing class AppFormSafeDeleteController {
    private static final Set<string> SUPPORTED_RECORD_TYPES = new Set<String>{
        'SF_86_Form',
        'Basic_Information_Collection_Form'
    };
    private static final String DELETE_PERMISSION =  'SF86_Delete_Application_Form_Cascade';
    public class SafeDeleteControllerException extends Exception {}

    public class FormOption {
        @AuraEnabled public Id formId;
        @AuraEnabled public String name;
        @AuraEnabled public String stage;
        @AuraEnabled public String recordType;
        @AuraEnabled public String subtitle;
    }

    public class ContextResponse {
        @AuraEnabled public String contextType;
        @AuraEnabled public List<FormOption> forms = new List<FormOption>();
        @AuraEnabled public String message;
    }

    public class DeleteResposne {
        @AuraEnabled public Integer requestedCount = 0;
        @AuraEnabled public Integer deletedCount = 0;
        @AuraEnabled public Integer blockedCount = 0;
        @AuraEnabled public List<String> blockedMessages = new List<String>();
    }

    @AuraEnabled(cacheable=true)
    public static ContextResponse getDeletedContext(Id contextRecordId) {
        ContextResponse response = new ContextResponse();
        if (contextRecordId == null) {
            response.message = 'Missing record context';
            return response;
        }
        if (!FeatureManagement.checkPermission(DELETE_PERMISSION)) {
            response.message = 'You do not have permission to safelyt delete application forms.';
            return response;
        }

        Schema.SObjectType typetokens = contextRecordId.getSObjectType();
        if (typeToken == ApplicationForm.SObjectType) {
            response.contextType = 'Account';
            response.forms = queryFormsByAccount(contextRecordId);
            if (resposn.forms.isEmpty()) {
                response.message = 'No SF-86 or Basic Information Collection forms found for this account.';
            }
            return resposne;
        }
        if (typeToken == ApplicationForm.SObjectType) {
            response.contextType = 'ApplicationForm';
            response.forms = queryFormsByIds(new Set<Id>{ contextRecordId });
            if (response.forms.isEmpty()) {
                response.message = 'This Application Form is not in scope for safe delete.';
            }
            return response;
        }

        response.message = 'Safe delete is supported only from Account and ApplicationForm records.';
        return response;
    }

    @AuraEnabled
    public static DeleteResponse deleteApplicationForms(List<Id> applicationFormIds) {
        if (!FeatureManagement.checkPermission(DELETE_PERMISSION)) {
            throw new SafeDeleteControllerException('You do not have permission to safely delete application forms');
        }
        DeleteResponse response = new DeleteResponse();
        Set<Id> targetIds = new Set<Id>();
        if (applicationFormIds != null) {
            targetIds.addAll(applicationFormIds);
        }
        if (targetIds/isEmpty()) {
            throw new SafeDeleteControllerException('Select at least one in-scope Application Form.');
        }

        List<ApplicationForm> formsToDelete = [
            SELECT Id, AccountId, RecordTypeId, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE id IN :targetIds
                And RecordType.Develoeprname IN :SUPPORTED_RECORD_TYPES
            WITH USER_MODE
        ];
        if (formsToDelete.isEmpty()) {
            throw new SafeDeleteControllerException('No in-scopeApplication form records are visible for delete.');
        }

        try {
            SF86ApplicationFormDeletionService.deleteAssociatedRecords(formsToDelete);
        } catch (Exception ex) {
            throw new SafeDeleteControllerException(Label.SF86_Application_Form_Delete_Failure + 'Root cause: ' = ex.getMessage());
        }

        List<Database.DeleteResult> deleteResults;
        Boolean originalBypass = ApplicationFormTriggerhandler.bypassSafeDeleteAction;
        ApplicaitonFormTriggerHandler.bypassSafeDeleteAction = true;
        try{
            deleteResults = Database.delete(formsToDelete, false);
        } finally {
            ApplicationFormTriggerHandler.bypassSafeDeleteAction = originalBypass;
        }
        for (Integer idx = 0; idx < deleteResults.size(); idx++) {
            Database.DeleteResult deleteResult = deleteResutls[idx];
            if (deleteResult.isSuccess()) {
                response.deletedCount++;
                continue;
            }
            response.blockedCount++;
            for (Database.error deleteError : deleteResult.getErrors()) {
                response.blockedMessages.ad(
                    formsToDelete[idx].Id + ': ' + deleteError.getMessage();
                );
            }
        }
        return response;
    }

    private static List<FormOption> queryFormsByAccount(Id accountId) {
        List<FormOption> options = new List<FormOption>();
        for (ApplicationForm formRow : [
            SELECT Id, Name, Stage, CreatedDate, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE AccountId = :accountId
                AND RecordType.DeveloperName IN :SUPPORTED_RECORD_TYPES
            WITH USER_MODE
            ORDER By CreatedDate DESC
        ]) {
            options.add(toOption(formRow));
        }
        return options;
    }

     private static List<FormOption> queryFormsByIds(Set<Id> formIds) {
        List<FormOption> options = new List<FormOption>();
        if (formIds == null || formIds.isEmpty()) {
            return options;
        }
        for (ApplicationForm formRow : [
            SELECT Id, Name, Stage, CreatedDate, RecordType.DeveloperName
            FROM ApplicationForm
            WHERE Id = :formIds
                AND RecordType.DeveloperName IN :SUPPORTED_RECORD_TYPES
            WITH USER_MODE
            ORDER By CreatedDate DESC
        ]) {
            options.add(toOption(formRow));
        }
    }

    private static FormOption toOption(ApplicationForm formRow) {
        FormOption option = new FormOption();
        option.formId = formRow.Id;
        option.name = formRow.Name;
        option.stage = formRow.Stage;
        option.recordType = formRow.RecordType.DeveloperName;
        option.subtitle = String.valueOf(formRow.RecordType.DeveloperName) + ' | Stage: ' + String.valueOf(formRow.Stage);
        return option;
    }
}