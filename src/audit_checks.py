"""
Data validation and audit functions for dataset quality checks.

This module provides reusable functions to identify and report data quality issues
including missing values, duplicates, inconsistencies, and structural problems.
"""

import pandas as pd
import numpy as np
from typing import Dict, List, Tuple, Optional
from pathlib import Path


def check_missing(df: pd.DataFrame) -> pd.DataFrame:
    """
    Check for missing values in the dataset.
    
    Args:
        df: Input DataFrame
        
    Returns:
        DataFrame with missing value statistics by column, sorted by missing count
    """
    missing = df.isnull().sum()
    missing_pct = (missing / len(df)) * 100
    
    result = pd.DataFrame({
        'column': df.columns,
        'missing_count': missing.values,
        'missing_percentage': missing_pct.values.round(2)
    })
    
    return result.sort_values('missing_count', ascending=False).reset_index(drop=True)


def check_duplicates(df: pd.DataFrame, subset: Optional[List[str]] = None) -> Dict:
    """
    Check for duplicate rows in the dataset.
    
    Args:
        df: Input DataFrame
        subset: List of columns to consider for duplicate check. If None, uses all columns.
        
    Returns:
        Dictionary with duplicate statistics and indices of duplicate rows
    """
    duplicates = df.duplicated(subset=subset, keep='first')
    total_duplicates = duplicates.sum()
    
    return {
        'total_rows': len(df),
        'duplicate_rows': int(total_duplicates),
        'duplicate_percentage': round((total_duplicates / len(df)) * 100, 2),
        'unique_rows': len(df) - int(total_duplicates),
        'duplicate_indices': df[duplicates].index.tolist()
    }


def check_data_types(df: pd.DataFrame) -> pd.DataFrame:
    """
    Analyze data types in the dataset.
    
    Args:
        df: Input DataFrame
        
    Returns:
        DataFrame with data type information including sample values
    """
    dtype_info = pd.DataFrame({
        'column': df.columns,
        'dtype': df.dtypes.astype(str).values,
        'non_null_count': df.count().values,
        'unique_values': df.nunique().values,
        'sample_values': [str(df[col].dropna().unique()[:3].tolist()) for col in df.columns]
    })
    
    return dtype_info


def check_duplicate_columns(df: pd.DataFrame) -> Dict:
    """
    Check for duplicate column names in the dataset.
    
    Args:
        df: Input DataFrame
        
    Returns:
        Dictionary with duplicate column information
    """
    col_counts = pd.Series(df.columns).value_counts()
    duplicated = col_counts[col_counts > 1]
    
    return {
        'has_duplicates': len(duplicated) > 0,
        'duplicate_columns': duplicated.to_dict() if len(duplicated) > 0 else {},
        'total_columns': len(df.columns),
        'unique_columns': len(df.columns.unique())
    }


def check_outliers(df: pd.DataFrame, columns: Optional[List[str]] = None, method: str = 'iqr') -> Dict:
    """
    Identify potential outliers using IQR or Z-score method.
    
    Args:
        df: Input DataFrame
        columns: List of numeric columns to check. If None, checks all numeric columns.
        method: Detection method - 'iqr' (default) or 'zscore'
        
    Returns:
        Dictionary with outlier information by column
    """
    if columns is None:
        columns = df.select_dtypes(include=[np.number]).columns.tolist()
    
    outliers = {}
    total_outliers = 0
    
    for col in columns:
        if col in df.columns and pd.api.types.is_numeric_dtype(df[col]):
            col_data = df[col].dropna()
            
            if method == 'iqr':
                Q1 = col_data.quantile(0.25)
                Q3 = col_data.quantile(0.75)
                IQR = Q3 - Q1
                lower_bound = Q1 - 1.5 * IQR
                upper_bound = Q3 + 1.5 * IQR
            else:  # zscore
                mean = col_data.mean()
                std = col_data.std()
                lower_bound = mean - 3 * std
                upper_bound = mean + 3 * std
            
            outlier_mask = (df[col] < lower_bound) | (df[col] > upper_bound)
            outlier_count = outlier_mask.sum()
            total_outliers += outlier_count
            
            outliers[col] = {
                'outlier_count': int(outlier_count),
                'lower_bound': round(float(lower_bound), 4),
                'upper_bound': round(float(upper_bound), 4),
                'percentage': round((outlier_count / len(df)) * 100, 2),
                'outlier_indices': df[outlier_mask].index.tolist()[:10]  # First 10 indices
            }
    
    return {
        'by_column': outliers,
        'total_outliers': total_outliers,
        'method': method
    }


def calculate_quality_score(df: pd.DataFrame) -> Dict:
    """
    Calculate a comprehensive data quality score.
    
    Args:
        df: Input DataFrame
        
    Returns:
        Dictionary with individual scores and overall quality score
    """
    scores = {}
    
    # 1. Completeness Score
    total_elements = df.shape[0] * df.shape[1]
    null_count = df.isnull().sum().sum()
    scores['completeness'] = round(1 - (null_count / total_elements), 4) if total_elements > 0 else 1.0
    
    # 2. Uniqueness Score
    duplicate_count = df.duplicated().sum()
    scores['uniqueness'] = round(1 - (duplicate_count / len(df)), 4) if len(df) > 0 else 1.0
    
    # 3. Type Consistency Score
    type_inconsistent = 0
    for col in df.columns:
        if df[col].dtype == 'object':
            non_null_types = df[col].dropna().apply(type).unique()
            if len(non_null_types) > 1:
                type_inconsistent += 1
    scores['type_consistency'] = round(1 - (type_inconsistent / df.shape[1]), 4) if df.shape[1] > 0 else 1.0
    
    # 4. Value Range Score (based on outliers)
    numeric_cols = df.select_dtypes(include=[np.number]).columns
    total_outliers = 0
    total_numeric_elements = len(numeric_cols) * len(df)
    
    for col in numeric_cols:
        Q1 = df[col].quantile(0.25)
        Q3 = df[col].quantile(0.75)
        IQR = Q3 - Q1
        outliers = ((df[col] < Q1 - 1.5 * IQR) | (df[col] > Q3 + 1.5 * IQR)).sum()
        total_outliers += outliers
    
    scores['value_range'] = round(1 - (total_outliers / total_numeric_elements), 4) if total_numeric_elements > 0 else 1.0
    
    # Overall weighted score
    weights = {'completeness': 0.3, 'uniqueness': 0.25, 'type_consistency': 0.2, 'value_range': 0.25}
    overall = sum(scores[k] * weights[k] for k in weights)
    scores['overall'] = round(overall, 4)
    
    return scores


def generate_audit_report(df: pd.DataFrame) -> Dict:
    """
    Generate a comprehensive audit report for the dataset.
    
    Args:
        df: Input DataFrame
        
    Returns:
        Dictionary containing complete audit statistics
    """
    report = {
        'dataset_info': {
            'rows': len(df),
            'columns': len(df.columns),
            'total_elements': len(df) * len(df.columns),
            'memory_usage_mb': round(df.memory_usage(deep=True).sum() / (1024 * 1024), 2)
        },
        'missing_values': check_missing(df).to_dict('records'),
        'duplicates': check_duplicates(df),
        'duplicate_columns': check_duplicate_columns(df),
        'data_types': check_data_types(df).to_dict('records'),
        'outliers': check_outliers(df),
        'quality_scores': calculate_quality_score(df)
    }
    
    return report


def clean_dataframe(df: pd.DataFrame, 
                    remove_duplicates: bool = True,
                    standardize_columns: bool = True) -> Tuple[pd.DataFrame, Dict]:
    """
    Clean the DataFrame by applying common data cleaning operations.
    
    Args:
        df: Input DataFrame
        remove_duplicates: Whether to remove duplicate rows
        standardize_columns: Whether to standardize column names
        
    Returns:
        Tuple of (cleaned DataFrame, dictionary of changes made)
    """
    df_clean = df.copy()
    changes = {'operations': []}
    
    # Remove duplicates
    if remove_duplicates:
        initial_rows = len(df_clean)
        df_clean = df_clean.drop_duplicates()
        removed = initial_rows - len(df_clean)
        changes['operations'].append(f'Removed {removed} duplicate rows')
        changes['duplicates_removed'] = removed
    
    # Standardize column names
    if standardize_columns:
        df_clean.columns = df_clean.columns.str.strip().str.replace(' ', '_')
        changes['operations'].append('Standardized column names')
    
    # Strip whitespace from string columns
    object_cols = df_clean.select_dtypes(include=['object']).columns
    for col in object_cols:
        df_clean[col] = df_clean[col].str.strip()
    changes['operations'].append(f'Stripped whitespace from {len(object_cols)} text columns')
    
    changes['final_shape'] = df_clean.shape
    
    return df_clean, changes


def save_cleaned_data(df: pd.DataFrame, output_path: str) -> str:
    """
    Save the cleaned DataFrame to a CSV file.
    
    Args:
        df: Cleaned DataFrame
        output_path: Path to save the CSV file
        
    Returns:
        Path to the saved file
    """
    path = Path(output_path)
    path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(path, index=False)
    return str(path)
