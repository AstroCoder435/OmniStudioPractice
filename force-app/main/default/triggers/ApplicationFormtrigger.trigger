trigger ApplicationFormtrigger on ApplicationForm (before delete) {
    if (Trigger.isBefore && Trigger.isDelete) {
        ApplicationFormTriggerHandler.beforeDelete(Trigger.old);
    }
}