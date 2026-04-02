-- 数据库迁移脚本：添加消息撤回功能
-- 执行时间：2026-04-02

USE `go_gin_chat`;

-- 为 messages 表添加 is_revoked 字段
ALTER TABLE `messages` 
ADD COLUMN `is_revoked` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否已撤回 0-否 1-是' 
AFTER `image_url`;

-- 说明：
-- is_revoked: 标记消息是否被撤回
-- 0: 未撤回（默认）
-- 1: 已撤回
