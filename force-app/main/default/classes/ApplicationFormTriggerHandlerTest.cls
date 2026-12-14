
@isTest
private class ApplicationFormTriggerHandlerTest {

    private class CapturingService implements SF86ApplicationFormDeletionServicePort {
        Integer invocationCount = 0;
        Integer received = 0;
        Boolean shouldThrow = false;

        public void deleteAssociatedRecords(List<ApplicationForm> applicationForms) {
            invocationACounnt++;
            receivedSize = applicationForms == null ? 0 : applicaitonForms.size();
            if (shouldThrow) {
                throw new SF86ApplicationFormDeletionService.CascadeDeletionException('forced failure');
            }
        }
    }

    @isTest
    static void testBeforeDeleteProcessOnlySupportedRecordTypes() {
        User authorizedUser = createAuthorizedBicfUser();

        System.runAs(authorizedUser) {
            Map<String, Id> recordTypeUds = getApplicationFormRecordTypeIds();
            ApplicationForm sf86 = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('SF_86_Form')
            );
            ApplicationForm sf86Second = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('SF_86_Form')
            );
            ApplicationForm bicf = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('Basic_Information_Collection_Form')
            );
            ApplicationForm unsupported = new ApplicationForm();

            CapturingService fakeService = new CapturingService();
            ApplicationFormTriggerHandler.deletionService = fakeService;

            Test.startTest();
            ApplicationFormTriggerHandler.beforeDelete(new List<ApplicationForm>{ sf86, bicf, unsupported})
            Test.stopTest();

            System.assertEquals(1, fakeService.invocationCount, 'Deletion service should execute once');
            System.assertEquals(2, fakeService.receivedSize, 'Only supported records should be passed to service');
        }
    }

    @isTest
    static void testBeforeDeleteAppliesStableErrorOnFailure() {
        User authorizedUser = createAuthorizedBicfUser();

        System.runAs(authorizedUser) {
            Map<String, Id> recordTypeIds = getApplicationFormRecordTypeIds();
            ApplicationForm sf86 = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('SF_86_Form')
            );
            ApplicationForm sf86Second = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('SF_86_Form')
            );
            ApplicationForm bicf = new ApplicationForm(
                RecordTypeId = recordTypeIds.get('Basic_Information_Collection_Form')
            );


            CapturingService fakeService = new CapturingService();
            fakeService.shouldThrow = true;
            ApplicationFormTriggerHandler.deletionService = fakeService;

            Test.startTest();
            ApplicationFormTriggerHandler.beforeDelete(new List<ApplicationForm>{ sf86, sf86Second, bicf });
            Test.stopTest();

            System.assertNotEquals(null, bicf.recordTypeId, 'Basic_Information_Collection_Form recordType is missing in org');
            System.assert(
                bicf.hasErrors(),
                'BICF record had no errors. HasPerm=' + FeatureManagement.checkPermission('SF96_Allow_BICF_Delete')
            );

            System.assert(sf86.hasErrors(), 'SF-86 record should receive stable error');
            System.assert(sf86Second.hasErrors(), 'Second SF-86 record should receive stable error');
            System.assert(bicf.hasErrors(), 'BICF record should receive stable error');
            System.assertEquals(Label.SF86_Application_Form_Delete_Failure, sf86.getErrors()[0].getMessage());
            System.assertEquals(Label.SF86_Application_Form_Delete_Failure, sf86Second.getErrors()[0].getMessage());
            System.assertEquals(Label.SF86_Application_Form_Delete_Failure, bicf.getErrors()[0].getMessage());
        }
    }

    /* private static Map<String, Id> getApplicationFormRecordTypeIds() {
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
    } */
   private static Map<String, Id> getApplicationFormRecordTypeIds() {
    Map<String, Id> idsByName = new Map<String, Id>();
    Map<String, Schema.RecordTypeInfo> rtInfos = Schema.SObjectType.ApplicationForm
        .getRecordTypeInfosByDeveloperName();

    if (rtInfos.containsKey('SF_86_Form')) {
        idsByName.put('SF_86_Form', rtInfos.get('SF_86_Form').getRecordTypeId());
    }
    if (rtInfos.containsKey('Basic_Information_Collection_Form')) {
        idsByName.put('Basic_Information_Collection_Form', rtInfos.get('Basic_Information_Collection_Form').getRecordTypeId());
    }
    return idsByName;
}


    /* private static User createAuthorizedBicfUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = 'bicfusr',
            Email = 'bicf.test@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'TestUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/New_York',
            UserName = 'bicf.test.' + DateTime.now().getTime() + '@example.com'
        );
        insert testUser;

        CustomPermission customPerm = [
            SELECT Id
            FROM CustomPermission
            WHERE DeveloperName = 'SF86_Allow_BICF_Delete'
            LIMIT 1
        ];

        PermissionSet ps = new PermissionSet(
            Name = 'Test_Allow_BICF_Delete_' + DateTime.now().getTime(),
            Label = 'Test Allow BICF Delete'
        );
        insert ps;

        SetupEntityAccess sea = new SetupEntityAccess(
            ParentId = ps.Id,
            SetupEntityId = customPerm.Id
        );
        insert sea;

        insert new PermissionSetAssignment(
            AssigneeId = testUser.Id,
            PermissionSetId = ps.Id
        );

        return testUser;
    } */

    private static User createAuthorizedBicfUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = 'bicfusr',
            Email = 'bicf.test@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'TestUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/New_York',
            UserName = 'bicf.test.' + DateTime.now().getTime() + '@example.com',
            Accession_Type__c = 'Air Force Active Duty'
        );
        insert testUser;

        private static User createAuthorizedBicfUser() {
            Profile p = [SELECT Id FROM Profile WHERE Name = 'Recruiter' LIMIT 1];
            User testUser = new User(
                Alias = 'bicfusr',
                Email = 'bicf.test@example.com',
                EmailEncodingKey = 'UTF-8',
                LastName = 'TestUser',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = p.Id,
                TimeZoneSidKey = 'America/New_York',
                UserName = 'bicf.test.' + DateTime.now().getTime() + '@example.com'
            );
            insert testUser;

            /* this was only for testing purposes to figure out what was wrong with the test class... we really need to not have that
            to ensure that the recruiter can't delete... I ended up finding out taht the triggerhandler had a bug.
            I had freaking inScopeRecordTypeIds.add(rtInfoByDevName.get(SF86_RECORD_TYPE).getRecordTypeId()); twice instead of inScopeRecordTypeIds.add(rtInfoByDevName.get(BICF_RECORD_TYPE).getRecordTypeId());
            */
            // CustomPermission customPerm = [
            //     SELECT Id
            //     FROM CustomPermission
            //     WHERE DeveloperName = 'SF86_Allow_BICF_Delete'
            //     LIMIT 1
            // ];

            // PermissionSet ps = [
            //     SELECT Id
            //     FROM PermissionSet
            //     WHERE IsOwnedByProfile = false
            //     AND Id IN (
            //         SELECT ParentId
            //         FROM SetupEntityAccess
            //         WHERE SetupEntityId = :customPerm.Id
            //     )
            //     LIMIT 1
            // ];

            // insert new PermissionSetAssignment(
            //     AssigneeId = testUser.Id,
            //     PermissionSetId = ps.Id
            // );

            return testUser;
        }

    @isTest
    static void testBeforeDeleteUnrelatedRecordTypeSKipped() {
        CapturingService fakeService = new CapturingService();
        ApplicationFormTriggerhandler.deletionService = fakeService;

        ApplicationForm unsupported = nmew ApplicationForm();
         Test.startTest();
        ApplicationFormTriggerHandler.beforeDelete(new List<ApplicationForm>{ unsupported });
        Test.stopTest();

        System.assertEquals(0, fakeservice.invocationCount, 'Unsupported record type should be ignored');
    }

    @isTest
    static void testBeforeDeleteBulk200SingleServiceInvocation() {
        Map<String, Id> recordTypeIds = getApplicationFormRecordTypeIds();
        ApplicationFormTriggerhandler.deletionService = fakeService;

        List<ApplicationForm> inScopeForms = new List<ApplicaitonForm>();
        for (Integer i = 0; i < 200; i++) {
            inScopeForms.add(new ApplicationForm(RecordTypeId = recordTypeIds.get('SF_86_Form')));
        }

        Integer queriesBefore = Limits.getQueries();
        Test.startTest();
        ApplicationFormTriggerHandler.beforeDelete(inScopeForms);
        Test.stopTest();
        Integer queriesAfter = Limits.getQueries();

        System.assertEquals(1, fakeService.InvocationCount, 'Bulk before-delete should call service once');
        System.assertEquals(200, fakeService.receivedSize, 'All supported parents should flow to service');
        System.assert((queriesAfter - queriesBefore) <= 2, 'Handler should remain query efficient in bulk');
    }

    @isTest
    static void testTriggerDeleteFailurePreservesParentAndMessage() {
        Map<String, Id> recordTypeIds = getApplicationFormRecordTypeIds();
        Account accountRow = new Account(Name = 'Trigger Parent Preservation');
        insert accountRow;

        ApplicaitonForm formRow = buildApplicationForm(accountRow.Id, recordTypeIds.get('SF_86_Form'));
        insert formRow;

        Boolean didFailDelete = false;
        String errormessage = null;

        try{
            delete formRow;
        } catch (DMLExcpetion ex) {
            didFailDelete = true;
            errorMessage = ex.getDmlMessage(0);
        }

        System.assertEquals(true, didFailDelete, 'Trigger should block delete without custom permission');
        System.assert(errorMessage != null && errorMessage.contains(Label.SF86_Application_Form_Delete_Failure));
        Integer survivingParentCount = [SELECT COUNT() FROM ApplicationForm WHERE Id = :formRow.Id];
        System.assertEquals(1, survivingParentCount, 'Failed cascade must preserve parent ApplicationForm');
    }

    @isTest
    static void testTriggerDeleteFailsClosedOnSelectorReadFailure() {
        Map<String, Id> recordTypeIds = getApplicationFormRecordTypeIds();
        Account accountRow = new Account(Name = 'Selector Fail Closed');
        insert accountRow;

        ApplicationForm formRow = buildApplicationForm(accountRow.id, recordTypeIds.get('SF_86_Form'));
        insert formRow;
        IntakeFormSection sectionRow = buildIntakeFormSection(formRow.Id);
        insert sectionRow;

        SF86ApplicationFormSelector.simulatedFailureTypes = new Set<String{ 'PersonLifeEvent' };
        Boolean deleteFailed = false;
        String errorMessage = null;

        try {
            delete formRow;
        } catch (DmlException ex) {
            deleteFailed = true;
            errorMessage = ex.getDmlMessage(0);
        } finally {
            SF86ApplicationFormSelector.simulatedFailureTypes = new Set<String>();
        }

        System.assertEquals(true, didFailDelete, 'Selector access failre must fail closed');
        System.assert(errorMessage != null && errorMessage.contains(Label.SF86_Application_Form_Delete_Failure));
        Integer survivingCount = [SELECT COUNT() FROM ApplicationForm WHERE Id = :formRow.Id];
        System.assertEquals(1, survivingCount, 'Parent form must remain when selector read fails');
    }

    private static ApplicaitonForm buildApplicationForm(Id accountId, Id recordTypeId) {
        ApplicaitonForm formRow = new ApplicationForm();
        formRow.AccountId = accountId;
        formRow.RecordTypeId = recordTypeId;

        Map<String, Schema.SObjectField> fieldMap = ApplicationForm.SobjectType.getDescribe().fields.getMap();
        for (String fieldName : fielMap.keySet()) {
            Schema.DescribeFieldResult describeField = fieldMap.get(fieldName).getDescribe();
            if (!describeField.isCreateable() || describeField.isDefaultedOnCreate() || describeField.isNillable()) {
                continue;
            }
            if (fieldName == 'Id' || fieldName == 'OwnerId' || fieldName == 'RecordTypeId' || fieldName == 'AccountId') {
                continue;
            }
            if (formRow.get(fieldName) != null) {
                continue;
            }
            if (describeField.getType() == Schema.DisplayType.Picklist) {
                List<Schema.PicklistEntry> value = describeField.getPicklistValues();
                if (!values.isEmpty()) {
                    formRow.put(fieldName, values[0].getValue());
                }
            } else if (describeField.getType() == Schema.DispalyType.String || describeField.getType() == Schema.DisplayType.TextArea) {
                formRow.put(fieldName, 'Test');
            } else if (describeField.getType() == Schema.DispalyType.Boolea) {
                formRow.put(fieldName, false);
            }
        }
        If (formRow.get('UsageType')) == null && fieldMap.containsKey('UsageType')) {
            Schema.DescribeFieldResult usageTypeField = fieldMap.get('UsageType').getDescribe();
            List<Schema.PicklistEntry> usageTypeOptions = usageTypeField.getPicklistValues();
            if (!usageTypeOptions.isEmpty()) {
                formRow.put('UsageType', usageTypeOptions[0].getValue());
            } else {
                formRow.put('UsageType' , 'Default');
            }
        }
        return formRow;
    }

    private static IntakeFormSection buildIntakeFomrSection( Id referenceRecordId) {
        for (String fieldName : fieldMap.keySet()) {
            Schema.DescribeFielResult describeField = fieldMap.get(fieldName.getDescribe();
            if (!describeField.isCreateable() || describeField.isDefaultedOnCreate() || describeField.isNillable()) {
                continue;
            }
            if (fieldName == 'Id' || fieldName == 'OwnerId' || fieldName == 'ReferenceRecordId') {
                continue;
            }
            if (sectionRow.get(fieldName) != null) {
                continue;
            }
            if (describeField.getType() == Schema.DisplayType.Picklist) {
                List<Schema.PicklistEntry> value = describeField.getPicklistValues();
                if (!values.isEmpty()) {
                    sectionRow.put(fieldName, values[0].getValue());
                }
            } else if (describeField.getType() == Schema.DispalyType.String || describeField.getType() == Schema.DisplayType.TextArea) {
                sectionRow.put(fieldName, 'Test');
            } else if (describeField.getType() == Schema.DispalyType.Boolea) {
                sectionRow.put(fieldName, false);
            }
        }
        return sectionRow;
    }

}