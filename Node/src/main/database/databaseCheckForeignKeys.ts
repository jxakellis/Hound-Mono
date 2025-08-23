import { type RowDataPacket } from 'mysql2';
import { DatabasePools, endDatabasePools, getPoolConnection } from './databaseConnections.js';
import { databaseQuery } from './databaseQuery.js';
import { serverLogger } from '../logging/loggers.js';
import { ENV } from '../config/env.js';

interface FkRow extends RowDataPacket {
  tableSchema: string;
  tableName: string;
  constraintName: string;
  fkColsCsv: string; // comma-joined, ordered by ORDINAL_POSITION
}

interface IndexRow extends RowDataPacket {
  tableSchema: string;
  tableName: string;
  indexName: string;
  idxColsCsv: string; // comma-joined, ordered by SEQ_IN_INDEX
}

async function checkForeignKeyIndexes(): Promise<void> {
  const schema = ENV.NODE_ENV === 'Production' ? ENV.DB_PROD_DATABASE : ENV.DB_DEV_DATABASE;

  const databaseConnection = await getPoolConnection(DatabasePools.general);

  const fkQuery = `
    SELECT
      kcu.CONSTRAINT_SCHEMA AS tableSchema,
      kcu.TABLE_NAME       AS tableName,
      kcu.CONSTRAINT_NAME  AS constraintName,
      GROUP_CONCAT(kcu.COLUMN_NAME ORDER BY kcu.ORDINAL_POSITION) AS fkColsCsv
    FROM information_schema.KEY_COLUMN_USAGE kcu
    WHERE kcu.CONSTRAINT_SCHEMA = ?
      AND kcu.REFERENCED_TABLE_NAME IS NOT NULL
    GROUP BY kcu.CONSTRAINT_SCHEMA, kcu.TABLE_NAME, kcu.CONSTRAINT_NAME
  `;

  const idxQuery = `
    SELECT
      s.TABLE_SCHEMA AS tableSchema,
      s.TABLE_NAME   AS tableName,
      s.INDEX_NAME   AS indexName,
      GROUP_CONCAT(s.COLUMN_NAME ORDER BY s.SEQ_IN_INDEX) AS idxColsCsv
    FROM information_schema.STATISTICS s
    WHERE s.TABLE_SCHEMA = ?
    GROUP BY s.TABLE_SCHEMA, s.TABLE_NAME, s.INDEX_NAME
  `;

  try {
    const [fkRows, idxRows] = await Promise.all([
      databaseQuery<FkRow[]>(databaseConnection, fkQuery, [schema]),
      databaseQuery<IndexRow[]>(databaseConnection, idxQuery, [schema]),
    ]);

    // Build lookup without Maps or loops
    type IndexEntry = { name: string; cols: string[] };
    const indexMap: Record<string, IndexEntry[]> = idxRows.reduce((acc, r) => {
      const key = `${r.tableSchema}.${r.tableName}`;
      const entry: IndexEntry = { name: r.indexName, cols: r.idxColsCsv.split(',') };
      (acc[key] ??= []).push(entry);
      return acc;
    }, {} as Record<string, IndexEntry[]>);

    // Offenders = FKs with no index whose leftmost columns match the FK column list
    const offenders = fkRows
      .map((fk) => {
        const fkCols = fk.fkColsCsv.split(',');
        const key = `${fk.tableSchema}.${fk.tableName}`;
        const tableIdxs = indexMap[key] ?? [];

        const hasCoveringIndex = tableIdxs.some((idx) => idx.cols.length >= fkCols.length
          && fkCols.every((c, i) => idx.cols[i] === c));

        return hasCoveringIndex
          ? null
          : { tableName: fk.tableName, constraintName: fk.constraintName, fkCols };
      })
      .filter((x): x is { tableName: string; constraintName: string; fkCols: string[] } => x !== null);

    if (offenders.length === 0) {
      serverLogger.info('All foreign key columns are properly indexed.');
    }
    else {
      serverLogger.warn('Foreign keys without a covering leftmost index:');
      offenders.forEach((o) => {
        serverLogger.warn(`${o.tableName}(${o.fkCols.join(', ')}) -> ${o.constraintName}`);
      });
      serverLogger.warn(
        'Tip: create an index whose leftmost columns match the FK column order (for composite FKs, column order matters).',
      );
    }
  }
  finally {
    databaseConnection.release();
    await endDatabasePools();
  }
}

await checkForeignKeyIndexes();
