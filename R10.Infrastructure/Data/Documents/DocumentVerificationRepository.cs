using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Core.Queries.Shared;
using System;
using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;

namespace R10.Infrastructure.Data
{

    public class DocumentVerificationRepository : IDocumentVerificationRepository
    {
        protected readonly ApplicationDbContext _dbContext;
        public DocumentVerificationRepository(ApplicationDbContext dbContext)
        {
            _dbContext = dbContext;
        }

        public async Task<List<DocumentVerificationNewDTO>> GetDocVerificationNewDocs(DocumentVerificationSearchCriteriaDTO criteria)
        {
            var sql = SqlHelper.BuildSql("procSysDocumentVerificationNewView", criteria);
            var parameters = SqlHelper.BuildSqlParameters(criteria);

            var result = await _dbContext.DocumentVerificationNewDTO.FromSqlRaw(sql, parameters.ToArray()).AsNoTracking().ToListAsync();
            return result;
        }

        public async Task<List<DocumentVerificationDTO>> GetDocVerificationDocuments(DocumentVerificationSearchCriteriaDTO criteria)
        {
            var sql = SqlHelper.BuildSql("procSysDocumentVerification", criteria);
            var parameters = SqlHelper.BuildSqlParameters(criteria);

            var result = await _dbContext.DocumentVerificationDTO.FromSqlRaw(sql, parameters.ToArray()).AsNoTracking().ToListAsync();
            return result;
        }

        public async Task<List<DocumentVerificationActionDTO>> GetDocVerificationActions(DocumentVerificationSearchCriteriaDTO criteria)
        {
            var sql = SqlHelper.BuildSql("procSysDocumentVerification", criteria);
            var parameters = SqlHelper.BuildSqlParameters(criteria);

            var result = await _dbContext.DocumentVerificationActionDTO.FromSqlRaw(sql, parameters.ToArray()).AsNoTracking().ToListAsync();
            return result;
        }       
    }
}
