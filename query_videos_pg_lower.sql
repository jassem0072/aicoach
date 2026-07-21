SELECT id, title, uploadedby, analysisstatus, processingstatus, LENGTH(analysisdata) as analysisdatalen FROM videos ORDER BY uploadedat DESC LIMIT 10;
