const reminderActionTypeColumns = `
rat.reminderActionTypeId,
rat.internalValue,
rat.readableValue,
rat.emoji,
rat.sortOrder,
0 AS isDefault,
rat.allowsCustom
`;

// TODO FUTURE DEPREC <= 4.2.0 remove isDefault

type ReminderActionTypeRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    reminderActionTypeId: number
    internalValue: string
    readableValue: string
    emoji: string
    sortOrder: number
    allowsCustom: number
};

export {
  type ReminderActionTypeRow,
  reminderActionTypeColumns,
};
