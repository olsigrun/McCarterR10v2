using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Infrastructure.Data.Patent.mappings
{
    public class PatCEQuestionCountryMap : IEntityTypeConfiguration<PatCEQuestionCountry>
    {
        public void Configure(EntityTypeBuilder<PatCEQuestionCountry> builder)
        {
            builder.ToTable("tblPatCEQuestionCountry");
            builder.HasIndex(c => new { c.KeyId, c.CostId }).IsUnique();
            builder.HasOne(c => c.CostEstimator).WithMany(c => c.PatCEQuestionCountries).HasPrincipalKey(c => c.KeyId).HasForeignKey(d => d.KeyId);
        }
    }
}
