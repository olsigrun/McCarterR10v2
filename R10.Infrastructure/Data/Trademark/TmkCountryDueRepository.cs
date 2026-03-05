using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.Entities.Trademark;
using R10.Core.Interfaces;
using System.Linq;
using System.Threading.Tasks;
using System;
using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;
using R10.Core.DTOs;

namespace R10.Infrastructure.Data
{
    public class TmkCountryDueRepository : ITmkCountryDueRepository
    {
        private readonly ApplicationDbContext _dbContext;
        public TmkCountryDueRepository(ApplicationDbContext dbContext) 
        {
            _dbContext = dbContext;
        }

        public async Task GenerateCountryLawActions(CountryLawRetroParam criteria)
        {

            using (SqlCommand cmd = new SqlCommand("procTmkCL_Gen_ActionsRetro"))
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
