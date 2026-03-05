using System;
using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Interfaces;

namespace R10.Infrastructure.Data
{
    public class AuditRepository : EFRepository<AuditHeaderDTO>, IAuditRepository
    {
        public AuditRepository(ApplicationDbContext dbContext) : base(dbContext) { }


        public async Task<List<AuditHeaderDTO>> GetAuditLogHeader(AuditSearchDTO searchCriteria)
        {

            var sql = SqlHelper.BuildSql("procAudWebLogHeader", searchCriteria);
            var parameters = SqlHelper.BuildSqlParameters(searchCriteria);
            var result = await _dbContext.AuditHeaderDTO.FromSqlRaw(sql, parameters.ToArray()).AsNoTracking().ToListAsync();
            return result;

          
        }

        public async Task<List<AuditKeyDTO>> GetAuditKey(string systemType, int audTrailId)
        {
            var result = await _dbContext.AuditKeyDTO.FromSqlRaw("Exec procAudWebLogKey @SystemType, @AudTrailId",
                                    new SqlParameter("@SystemType", systemType), new SqlParameter("@AudTrailId", audTrailId))
                                    .AsNoTracking().ToListAsync();
            return result;
        }


        public async Task<List<AuditDetailDTO>> GetAuditLogDetail(string systemType, int audTrailId)
        {
            var result = await _dbContext.AuditDetailDTO.FromSqlRaw("Exec procAudWebLogDetail @SystemType, @AudTrailId",
                                    new SqlParameter("@SystemType", systemType), new SqlParameter("@AudTrailId", audTrailId))
                                    .AsNoTracking().ToListAsync();
            return result;
        }

        public async Task<List<LookupDTO>> GetAuditLookup(string systemType, string dataType)
        {
            var result = await  _dbContext.AuditLookupDTO.FromSqlRaw("Exec procAudWebLookup @SystemType, @DataType",
                                                 new SqlParameter("@SystemType", systemType), new SqlParameter("@DataType", dataType))
                                                 .AsNoTracking().ToListAsync();
            return result;
        }

        public async Task<List<AuditReportDTO>> GetAuditReport(AuditSearchDTO searchCriteria)
        {

            var sql = SqlHelper.BuildSql("procAudWebReport", searchCriteria);
            var parameters = SqlHelper.BuildSqlParameters(searchCriteria);
            var result = await _dbContext.AuditReportDTO.FromSqlRaw(sql, parameters.ToArray()).AsNoTracking().ToListAsync();
            return result;


        }
    }
}
