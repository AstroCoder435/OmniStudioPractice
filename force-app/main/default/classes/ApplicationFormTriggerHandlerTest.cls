
@isTest
private class ApplicationFormTriggerHandlerTest {

    @isTest
    static void testBeforeDeleteProcessOnlySupportedRecordTypes() {
        Map<String, Id> recordTypeUds = getApplicationFormRecordTypeIds();
        ApplicationForm sf86 = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('SF_86_Form')
        );
        ApplicationForm sf86Second = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('SF_86_Form')
        );
        ApplicationForm sf86 = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('Basic_Information_Collection_Form')
        );
        ApplicationForm unsupported = new ApplicationForm();

        CapturingService fakeService = new CapturingService();
        ApplicationFormTriggerHandler.deletionService = fakeService;

        Test.startTest();
        ApplicationFormTriggerHandler.beforeDelete(new List<ApplicationForm>{ sf86, bicf, unsupported})
        Test.stopTest();

        System.assertEquals(1, fakeService.invocationCount, 'Deletion service should execute once');
        System.assertEquals(2, fakeService.receivedSize, 'Only supported records should bne passed to service');
    }

    @isTest
    static void testBeforeDeleteAppliesStableErrorOnFailure() {
        Map<String, Id> recordTypeUds = getApplicationFormRecordTypeIds();
        ApplicationForm sf86 = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('SF_86_Form')
        );
        ApplicationForm sf86Second = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('SF_86_Form')
        );
        ApplicationForm sf86 = new ApplicationForm(
            RecordTypeId = recordTypeIds.get('Basic_Information_Collection_Form')
        );

        CapturingService fakeService = new CapturingService();
        fakeService.shouldThrow = true;
        ApplicationFormTriggerHandler.deletionService = fakeService;

        Test.startTest();
        ApplicationFormTriggerHandler.beforeDelete(new List<ApplicationForm>{ sf86, bicf, unsupported})
        Test.stopTest();

        System.assert(sf86.hasErrors(), 'SF-86 record should receive stable error');
        System.assert(sf86Second.hasErrors(), 'Second SF-86 record should receivestable error');
        System.assert(bicf.hasErrors(), 'BICF record should receive stable error');
        System.assertEquals(Labe.SF86_Application_Form_Delete_Failure, sf86.getErrors()[0].getMessage());
        System.assertEquals(Label.SF86_Application_Form_Delete_Failure, sf86Second.getErrors()[0].getMessage());
        System.assertEquals(Label.SF86_Application_Form_Delete_Failure, bicf.getErrors()[0].getMessage());
    }

    private static Map<String, Id> getApplicationFormRecordTypeIds() {
        Map<String, Id> idsByName = new Map<String, Id>();
        for (RecordType recordTypeRow : [
            SELECT Id, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'ApplicationForm'
                AND DeveloperName IN ('SF_86_Form', 'Basic_Information_Collection_Form')
        ]) {
            idsByName.put(recordTypeRow.DeveloperName, recordTypeRow.Id);
        }
        return idsByName;
    }
}