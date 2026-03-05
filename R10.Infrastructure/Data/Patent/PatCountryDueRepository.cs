using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Interfaces;
using System.Data;
using Microsoft.Data.SqlClient;

namespace R10.Infrastructure.Data
{
    public class PatCountryDueRepository : IPatCountryDueRepository
    {
        private readonly ApplicationDbContext _dbContext;
        public PatCountryDueRepository(ApplicationDbContext dbContext)
        {
            _dbContext = dbContext;
        }
    
        public async Task GenerateCountryLawActions(CountryLawRetroParam criteria)
        {
            using (SqlCommand cmd = new SqlCommand("procPatCL_Gen_ActionsRetro"))
            {
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.CommandTimeout = 0;
                cmd.Connection = _dbContext.Database.GetDbConnection() as SqlConnection;
                if (cmd.Connection?.State == ConnectionState.Closed)
                    cmd.Connection.Open();

                SqlCommandBuilder.DeriveParameters(cmd);
                cmd.FillParamValues(criteria);
                await cmd.ExecuteNonQueryAsync();
            }
        }
    }
}
