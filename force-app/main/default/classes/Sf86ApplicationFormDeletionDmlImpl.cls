public with sharing class Sf86ApplicationFormDeletionDmlImpl implements SF86ApplicationFormDeletionDml {
    public void deleteRecords(List<SObject> records) {
        if (records == null || records.isEmpty()) {
            return;
        }
        try {
            Database.delete(records, AccessLevel.USER_MODE);
        } catch (Exception ex) {
            throw new SF86ApplicationFormDeletionService.CascadeDeletionException(ex.getMessage());
        }
    }
}