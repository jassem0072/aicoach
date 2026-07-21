SELECT id, title, uploadedBy, analysisStatus, processingStatus, length(analysisData) as analysisDataLen FROM videos ORDER BY uploadedAt DESC LIMIT 10;
