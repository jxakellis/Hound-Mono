const transactionLinksColumns = `
  tl.transactionId,
  tl.userId,
  tl.familyId
`;

type TransactionLinksRow = {
  transactionId: number;
  userId: string;
  familyId: string;
};

export {
  type TransactionLinksRow,
  transactionLinksColumns,
};
